import Darwin
import Foundation

/// Records which browsers have a connected host, so the leader takes the shortcut only in a
/// browser whose extension can answer it.
///
/// A host holds a shared advisory lock on its browser's presence file while it runs. The kernel
/// drops the lock when the host exits, so a crashed host cannot leave its browser marked present.
/// A browser is present while any process holds that lock, which the leader tests by trying to
/// take it exclusively. Locks belong to open file descriptions, so the probe's own descriptor
/// never disturbs a lock this process holds through another.
public final class BrowserPresence: @unchecked Sendable {
  private let directory: URL
  private let lock = NSLock()
  private var announcement: (file: URL, descriptor: Int32)?

  public init(directory: URL) {
    self.directory = directory
  }

  /// Marks the browser present until this process exits.
  ///
  /// Call it again periodically: if the presence file was removed (by a cache cleaner or an
  /// uninstall), the next call locks a recreated file, as `ProcessLeaderElection` does.
  public func announce(_ bundleID: String) {
    lock.withLock {
      let file = presenceFile(for: bundleID)
      if let announcement {
        if announcement.file == file && Self.descriptor(announcement.descriptor, isFileAt: file) {
          return
        }
        Darwin.close(announcement.descriptor)
        self.announcement = nil
      }
      try? FileManager.default.createDirectory(
        at: directory,
        withIntermediateDirectories: true
      )
      let descriptor = file.path.withCString {
        Darwin.open($0, O_CREAT | O_RDWR | O_CLOEXEC, S_IRUSR | S_IWUSR)
      }
      guard descriptor >= 0 else { return }
      // A probe holds the exclusive lock only between two system calls, so waiting is brief.
      guard flock(descriptor, LOCK_SH) == 0 else {
        Darwin.close(descriptor)
        return
      }
      announcement = (file, descriptor)
    }
  }

  public func isPresent(_ bundleID: String) -> Bool {
    let descriptor = presenceFile(for: bundleID).path.withCString {
      Darwin.open($0, O_RDONLY | O_CLOEXEC)
    }
    guard descriptor >= 0 else { return false }
    defer { Darwin.close(descriptor) }
    if flock(descriptor, LOCK_EX | LOCK_NB) == 0 {
      _ = flock(descriptor, LOCK_UN)
      return false
    }
    return errno == EWOULDBLOCK
  }

  private func presenceFile(for bundleID: String) -> URL {
    directory.appendingPathComponent("browser-\(bundleID).presence")
  }

  private static func descriptor(_ descriptor: Int32, isFileAt file: URL) -> Bool {
    var held = stat()
    var current = stat()
    guard fstat(descriptor, &held) == 0, stat(file.path, &current) == 0 else { return false }
    return held.st_dev == current.st_dev && held.st_ino == current.st_ino
  }

  deinit {
    if let announcement { Darwin.close(announcement.descriptor) }
  }
}
