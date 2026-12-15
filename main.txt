
#!/usr/bin/env bash
set -euo pipefail

REPO="https://github.com/Shu045/prmgr"
APP="prmgr"
INSTALL_DIR="/usr/local/bin"

info() {
    echo "[PRMGR] $*"
}

error() {
    echo "[PRMGR] ERROR: $*" >&2
    exit 1
}

for cmd in curl tar sha256sum uname; do
    command -v "$cmd" >/dev/null 2>&1 ||
        error "Missing dependency: $cmd"
done

# Detect Linux
[ "$(uname -s)" = "Linux" ] ||
    error "This installer supports Linux only."

# Detect architecture
case "$(uname -m)" in
    x86_64|amd64)
        TARGET="x86_64-unknown-linux-gnu"
        ;;
    aarch64|arm64)
        TARGET="aarch64-unknown-linux-gnu"
        ;;
    *)
        error "Unsupported architecture: $(uname -m)"
        ;;
esac

info "Detected target: $TARGET"

# Fetch latest release
API="https://api.github.com/repos/$REPO/releases/latest"

RELEASE="$(curl -fsSL "$API")" ||
    error "Could not fetch latest release."

TAG="$(echo "$RELEASE" | grep -o '"tag_name": *"[^"]*"' | head -1 | cut -d '"' -f4)"

[ -n "$TAG" ] ||
    error "No published release found."

info "Latest version: $TAG"

# Download assets
BASE_URL="https://github.com/$REPO/releases/download/$TAG"

ARCHIVE="$APP-$TARGET.tar.gz"
CHECKSUM="$APP-$TARGET.sha256"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

info "Downloading $ARCHIVE..."

curl -fLsS "$BASE_URL/$ARCHIVE" -o "$TMP_DIR/$ARCHIVE" ||
    error "Binary not available for $TARGET."

curl -fLsS "$BASE_URL/$CHECKSUM" -o "$TMP_DIR/$CHECKSUM" ||
    error "Checksum file not found."

# Verify checksum
info "Verifying checksum..."

cd "$TMP_DIR"
sha256sum -c "$CHECKSUM" ||
    error "Checksum verification failed."

# Extract
tar -xzf "$ARCHIVE"

[ -f "$APP" ] ||
    error "Binary not found in archive."

# Install
info "Installing PRMGR..."

if [ -w "$INSTALL_DIR" ]; then
    install -m 755 "$APP" "$INSTALL_DIR/$APP"
else
    command -v sudo >/dev/null 2>&1 ||
        error "sudo is required to install into $INSTALL_DIR."

    sudo mkdir -p "$INSTALL_DIR"
    sudo install -m 755 "$APP" "$INSTALL_DIR/$APP"
fi

info "PRMGR installed successfully!"
info "Run: prmgr"
