
#!/usr/bin/env bash

set -Eeuo pipefail

# Configuration
REPO="Shu045/prmgr"
APP="prmgr"
INSTALL_DIR="/usr/local/bin"

# Logging
info() {
    echo "[PRMGR] $*"
}

error() {
    echo "[PRMGR] ERROR: $*" >&2
    exit 1
}

# Check dependencies
for cmd in curl tar sha256sum uname sed grep head; do
    command -v "$cmd" >/dev/null 2>&1 ||
        error "Missing dependency: $cmd"
done

# Check operating system
OS="$(uname -s)"

if [ "$OS" != "Linux" ]; then
    error "This installer supports Linux only."
fi

# Detect architecture
ARCH="$(uname -m)"

case "$ARCH" in
    x86_64|amd64)
        TARGET="x86_64-unknown-linux-gnu"
        ;;
    aarch64|arm64)
        TARGET="aarch64-unknown-linux-gnu"
        ;;
    *)
        error "Unsupported architecture: $ARCH"
        ;;
esac

# Check for MUSL
if command -v ldd >/dev/null 2>&1; then
    if ldd --version 2>&1 | grep -qi musl; then
        error "Your system uses MUSL. PRMGR currently provides GNU Linux binaries."
    fi
fi

info "Detected architecture: $ARCH"
info "Selected target: $TARGET"

# Temporary directory
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

# Get latest release
info "Checking latest GitHub release..."

API="https://api.github.com/repos/$REPO/releases/latest"

TAG=""

# Try GitHub API first
if RELEASE="$(curl -fsSL \
    -H "Accept: application/vnd.github+json" \
    -H "User-Agent: PRMGR-Installer" \
    "$API" 2>/dev/null)"; then

    TAG="$(printf '%s\n' "$RELEASE" |
        sed -n 's/^[[:space:]]*"tag_name":[[:space:]]*"\([^"]*\)".*/\1/p' |
        head -n 1)"
fi

# Fallback: resolve GitHub's latest release redirect
if [ -z "$TAG" ]; then
    info "API lookup failed. Trying release redirect..."

    LATEST_URL="https://github.com/$REPO/releases/latest"

    RESPONSE="$(curl -sSL \
        -o /dev/null \
        -w '%{http_code} %{url_effective}' \
        "$LATEST_URL" 2>/dev/null || true)"

    HTTP_CODE="${RESPONSE%% *}"
    FINAL_URL="${RESPONSE#* }"

    if [ "$HTTP_CODE" = "200" ]; then
        case "$FINAL_URL" in
            */releases/tag/*)
                TAG="${FINAL_URL##*/}"
                ;;
        esac
    fi
fi

[ -n "$TAG" ] ||
    error "No published GitHub release found. Check https://github.com/$REPO/releases"

info "Latest version: $TAG"

# Asset URLs
BASE_URL="https://github.com/$REPO/releases/download/$TAG"

ARCHIVE="$APP-$TARGET.tar.gz"
CHECKSUM="$APP-$TARGET.sha256"

# Download binary
info "Downloading $ARCHIVE..."

curl -fLsS \
    "$BASE_URL/$ARCHIVE" \
    -o "$TMP_DIR/$ARCHIVE" ||
    error "Binary not found for $TARGET."

# Download checksum
info "Downloading SHA256 checksum..."

curl -fLsS \
    "$BASE_URL/$CHECKSUM" \
    -o "$TMP_DIR/$CHECKSUM" ||
    error "Checksum file not found."

# Verify checksum
info "Verifying SHA256..."

cd "$TMP_DIR"

sha256sum -c "$CHECKSUM" ||
    error "SHA256 verification failed!"

# Extract archive
info "Extracting archive..."

tar -xzf "$ARCHIVE"

[ -f "$APP" ] ||
    error "Executable not found inside archive."

# Install binary
info "Installing PRMGR..."

if [ "$(id -u)" -eq 0 ]; then
    mkdir -p "$INSTALL_DIR"
    install -m 755 "$APP" "$INSTALL_DIR/$APP"

elif [ -w "$INSTALL_DIR" ]; then
    mkdir -p "$INSTALL_DIR"
    install -m 755 "$APP" "$INSTALL_DIR/$APP"

else
    command -v sudo >/dev/null 2>&1 ||
        error "sudo is required to install into $INSTALL_DIR."

    sudo mkdir -p "$INSTALL_DIR"
    sudo install -m 755 "$APP" "$INSTALL_DIR/$APP"
fi

# Verify installation
[ -x "$INSTALL_DIR/$APP" ] ||
    error "Installation verification failed."

echo
info "PRMGR installed successfully!"
info "Version: $TAG"
info "Architecture: $TARGET"
info "Location: $INSTALL_DIR/$APP"
echo
info "Run PRMGR using: prmgr"
