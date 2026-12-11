#!/bin/bash
set -euo pipefail

PROJECT_ROOT=$(cd "$(dirname "$0")/.." && pwd)
SANDBOX=$(mktemp -d "${TMPDIR:-/tmp}/recent-tab-toggle-install-test.XXXXXX")
trap 'rm -rf "$SANDBOX"' EXIT

FAKE_HOST="$SANDBOX/fake-host"
printf '#!/bin/sh\nexit 0\n' > "$FAKE_HOST"
chmod +x "$FAKE_HOST"

export RTT_INSTALL_ROOT="$SANDBOX/install"
export RTT_BRAVE_USER_DATA_DIR="$SANDBOX/brave"
export RTT_HELIUM_USER_DATA_DIR="$SANDBOX/helium-user-data"
export RTT_CHROMIUM_NATIVE_HOST_DIR="$SANDBOX/chromium-native-hosts"
# Uninstall removes the coordination lock; never touch the developer's live installation.
export RTT_CACHE_ROOT="$SANDBOX/cache"
export RTT_HOST_BINARY="$FAKE_HOST"

"$PROJECT_ROOT/scripts/install.sh" >/dev/null
LOCK_FILE="$RTT_CACHE_ROOT/native-host.lock"
PRESENCE_FILE="$RTT_CACHE_ROOT/browser-net.imput.helium.presence"
mkdir -p "$RTT_CACHE_ROOT"
touch "$LOCK_FILE" "$PRESENCE_FILE"

INSTALLED_HOST="$RTT_INSTALL_ROOT/bin/recent-tab-toggle-host"
MANIFEST="$RTT_BRAVE_USER_DATA_DIR/NativeMessagingHosts/org.recenttabtoggle.host.json"
HELIUM_MANIFEST="$RTT_HELIUM_USER_DATA_DIR/NativeMessagingHosts/org.recenttabtoggle.host.json"
COMPAT_MANIFEST="$RTT_CHROMIUM_NATIVE_HOST_DIR/org.recenttabtoggle.host.json"
test -x "$INSTALLED_HOST"
test -f "$MANIFEST"
test -f "$HELIUM_MANIFEST"
test -f "$COMPAT_MANIFEST"

python3 - "$INSTALLED_HOST" "$MANIFEST" "$HELIUM_MANIFEST" "$COMPAT_MANIFEST" <<'PY'
import json, os, sys
manifests = [json.load(open(path)) for path in sys.argv[2:]]
for manifest in manifests:
    assert manifest["name"] == "org.recenttabtoggle.host"
    assert manifest["path"] == os.path.realpath(sys.argv[1])
    assert manifest["allowed_origins"] == [
        "chrome-extension://edcgmlcjhdpdanpfhgcnbkeppbaijbmd/"
    ]
PY

"$PROJECT_ROOT/scripts/uninstall.sh" >/dev/null
test ! -e "$INSTALLED_HOST"
test ! -e "$MANIFEST"
test ! -e "$HELIUM_MANIFEST"
test ! -e "$COMPAT_MANIFEST"
test ! -e "$LOCK_FILE"
test ! -e "$PRESENCE_FILE"
test ! -e "$RTT_CACHE_ROOT"

printf '✓ source install and uninstall are reversible\n'
