
#!/usr/bin/env bash
set -euo pipefail

# Change this to your GitHub username/repository.
REPO="YOUR_USERNAME/prmgr"

APP="prmgr"
INSTALL_DIR="/usr/local/bin"

info() {
    echo "[PRMGR] $1"
}

error() {
    echo "[PRMGR] ERROR: $1" >&2
    exit 1
}

# Check dependencies
for cmd in curl tar jq sha256sum; do
    command -v "$cmd" >/dev/null 2>&1 ||
        error "Missing dependency: $cmd"
done

# Detect architecture
ARCH="$(uname -m)"

case "$ARCH" in
    x86_64|amd64)
        if ldd --version 2>&1 | grep -qi musl; then
            TARGET="x86_64-unknown-linux-musl"
        else
            TARGET="x86_64-unknown-linux-gnu"
        fi
        ;;
    i386|i486|i586|i686)
        TARGET="i686-unknown-linux-gnu"
        ;;
    aarch64|arm64)
        if ldd --version 2>&1 | grep -qi musl; then
            TARGET="aarch64-unknown-linux-musl"
        else
            TARGET="aarch64-unknown-linux-gnu"
        fi
        ;;
    armv7l)
        TARGET="armv7-unknown-linux-gnueabihf"
        ;;
    armv6l)
        TARGET="arm-unknown-linux-gnueabihf"
        ;;
    arm*)
        error "Unsupported ARM architecture: $ARCH"
        ;;
    riscv64)
        TARGET="riscv64gc-unknown-linux-gnu"
        ;;
    ppc)
        TARGET="powerpc-unknown-linux-gnu"
        ;;
    ppc64)
        TARGET="powerpc64-unknown-linux-gnu"
        ;;
    ppc64le)
        TARGET="powerpc64le-unknown-linux-gnu"
        ;;
    s390x)
        TARGET="s390x-unknown-linux-gnu"
        ;;
    loongarch64)
        TARGET="loongarch64-unknown-linux-gnu"
        ;;
    *)
        error "Unsupported architecture: $ARCH"
        ;;
esac

info "Detected architecture: $ARCH"
info "Selected target: $TARGET"

# Get latest release
API="https://api.github.com/repos/$REPO/releases/latest"

RELEASE="$(curl -fsSL "$API")" ||
    error "Could not fetch latest GitHub release."

TAG="$(echo "$RELEASE" | jq -r '.tag_name')"

[ -n "$TAG" ] && [ "$TAG" != "null" ] ||
    error "No published release found."

ARCHIVE="${APP}-${TARGET}.tar.gz"
CHECKSUM="${APP}-${TARGET}.sha256"

info "Latest release: $TAG"
info "Downloading $ARCHIVE..."

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

ASSETS_URL="https://github.com/$REPO/releases/download/$TAG"

curl -fL "$ASSETS_URL/$ARCHIVE" \
    -o "$TMP_DIR/$ARCHIVE" ||
    error "Binary not available for $TARGET."

curl -fL "$ASSETS_URL/$CHECKSUM" \
    -o "$TMP_DIR/$CHECKSUM" ||
    error "SHA256 checksum not available."

# Verify checksum
info "Verifying SHA256..."

cd "$TMP_DIR"
sha256sum -c "$CHECKSUM" ||
    error "Checksum verification failed!"

# Extract binary
info "Extracting binary..."

tar -xzf "$ARCHIVE"

[ -f "$APP" ] ||
    error "Executable '$APP' not found in archive."

# Install
info "Installing to $INSTALL_DIR..."

if [ ! -d "$INSTALL_DIR" ]; then
    sudo mkdir -p "$INSTALL_DIR"
fi

sudo install -m 755 "$APP" "$INSTALL_DIR/$APP"

info "Installation successful!"
info "Run PRMGR using: prmgr"
