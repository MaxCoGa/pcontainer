#!/usr/bin/env bash
set -euo pipefail

IMAGE_NAME="pcontainer:busybox"
BUSYBOX_URL="https://busybox.net/downloads/binaries/1.35.0-x86_64-linux-musl/busybox"
WORK_DIR=".pcontainer-build"
INSTALL_CA=0
CA_BUNDLE_URL="https://curl.se/ca/cacert.pem"
KEEP_WORKDIR=0
SAVE_DOCKERFILE=0
SAVED_DOCKERFILE_PATH="Dockerfile"
SAVE_ROOTFS_TAR=0
SAVED_ROOTFS_TAR_PATH="rootfs.tar"

usage() {
  cat <<'EOF'
Build a minimal BusyBox image for Docker (from scratch rootfs).

Usage:
  scripts/build_busybox_image.sh [options]

Options:
  -i, --image-name <name>      Docker image name (default: pcontainer:busybox)
  -u, --busybox-url <url>      BusyBox binary URL
                               (default: https://busybox.net/downloads/binaries/1.35.0-x86_64-linux-musl/busybox)
  --install-ca                 Fetch CA bundle and install into rootfs so HTTPS works inside image
      --ca-bundle-url <url>    URL to fetch CA bundle (default: https://curl.se/ca/cacert.pem)
  -w, --work-dir <path>        Build workspace directory (default: .pcontainer-build)
  -d, --save-dockerfile [path] Save generated Dockerfile (default path: ./Dockerfile)
  -r, --save-rootfs-tar [path] Save generated rootfs.tar (default path: ./rootfs.tar)
  -k, --keep-workdir           Keep temporary build files
  -h, --help                   Show this help
EOF
}

log() {
  echo "[pcontainer] $*"
}

require_cmd() {
  local cmd="$1"
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Missing required command: $cmd" >&2
    exit 1
  fi
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -i|--image-name)
        IMAGE_NAME="$2"
        shift 2
        ;;
      -u|--busybox-url)
        BUSYBOX_URL="$2"
        shift 2
        ;;
      --install-ca)
        INSTALL_CA=1
        shift
        ;;
      --ca-bundle-url)
        CA_BUNDLE_URL="$2"
        shift 2
        ;;
      -w|--work-dir)
        WORK_DIR="$2"
        shift 2
        ;;
      -d|--save-dockerfile)
        SAVE_DOCKERFILE=1
        if [[ $# -gt 1 && "$2" != -* ]]; then
          SAVED_DOCKERFILE_PATH="$2"
          shift 2
        else
          shift
        fi
        ;;
      -r|--save-rootfs-tar)
        SAVE_ROOTFS_TAR=1
        if [[ $# -gt 1 && "$2" != -* ]]; then
          SAVED_ROOTFS_TAR_PATH="$2"
          shift 2
        else
          shift
        fi
        ;;
      -k|--keep-workdir)
        KEEP_WORKDIR=1
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        echo "Unknown option: $1" >&2
        usage
        exit 1
        ;;
    esac
  done
}

cleanup() {
  if [[ "$KEEP_WORKDIR" -eq 0 ]]; then
    rm -rf "$WORK_DIR"
  fi
}

create_rootfs() {
  local rootfs_dir="$1"

  mkdir -p \
    "$rootfs_dir/bin" \
    "$rootfs_dir/dev" \
    "$rootfs_dir/etc" \
    "$rootfs_dir/proc" \
    "$rootfs_dir/root" \
    "$rootfs_dir/sys" \
    "$rootfs_dir/tmp" \
    "$rootfs_dir/usr"

  chmod 1777 "$rootfs_dir/tmp"

  log "Downloading busybox binary from $BUSYBOX_URL"
  wget -q -O "$rootfs_dir/bin/busybox" "$BUSYBOX_URL"
  chmod 0755 "$rootfs_dir/bin/busybox"

  while IFS= read -r applet_path; do
    if [[ -z "$applet_path" || "$applet_path" == "bin/busybox" ]]; then
      continue
    fi

    mkdir -p "$(dirname "$rootfs_dir/$applet_path")"
    ln -sf /bin/busybox "$rootfs_dir/$applet_path"
  done < <("$rootfs_dir/bin/busybox" --list-full)

  wget https://github.com/MaxCoGa/pp/releases/download/v0.0.1-alpha/pp -O "$rootfs_dir/bin/pp"
  chmod 0755 "$rootfs_dir/bin/pp"

  cat > "$rootfs_dir/etc/passwd" <<'EOF'
root:x:0:0:root:/root:/bin/sh
EOF

  cat > "$rootfs_dir/etc/group" <<'EOF'
root:x:0:
EOF
}

build_image() {
  local rootfs_dir="$1"
  local tar_path="$WORK_DIR/rootfs.tar"
  local dockerfile_path="$WORK_DIR/Dockerfile"

  log "Creating rootfs archive"
  tar --numeric-owner --owner=0 --group=0 -C "$rootfs_dir" -cf "$tar_path" .

  if [[ "$SAVE_ROOTFS_TAR" -eq 1 ]]; then
    mkdir -p "$(dirname "$SAVED_ROOTFS_TAR_PATH")"
    cp "$tar_path" "$SAVED_ROOTFS_TAR_PATH"
    log "Saved rootfs tar to: $SAVED_ROOTFS_TAR_PATH"
  fi

  cat > "$dockerfile_path" <<'EOF'
FROM scratch
ADD rootfs.tar /
CMD ["/bin/sh"]
EOF

  if [[ "$SAVE_DOCKERFILE" -eq 1 ]]; then
    mkdir -p "$(dirname "$SAVED_DOCKERFILE_PATH")"
    cp "$dockerfile_path" "$SAVED_DOCKERFILE_PATH"
    log "Saved Dockerfile to: $SAVED_DOCKERFILE_PATH"
  fi

  log "Building Docker image: $IMAGE_NAME"
  docker build -t "$IMAGE_NAME" -f "$dockerfile_path" "$WORK_DIR"
}

install_ca_bundle() {
  local rootfs_dir="$1"

  log "Installing CA bundle into rootfs from $CA_BUNDLE_URL"

  mkdir -p "$rootfs_dir/etc/ssl/certs"

  if ! wget -q -O "$rootfs_dir/etc/ssl/certs/ca-certificates.crt.tmp" "$CA_BUNDLE_URL"; then
    echo "Error downloading CA bundle from $CA_BUNDLE_URL" >&2
    rm -f "$rootfs_dir/etc/ssl/certs/ca-certificates.crt.tmp"
    exit 1
  fi

  mv "$rootfs_dir/etc/ssl/certs/ca-certificates.crt.tmp" "$rootfs_dir/etc/ssl/certs/ca-certificates.crt"
  chmod 0644 "$rootfs_dir/etc/ssl/certs/ca-certificates.crt"

  # some expect /etc/ssl/cert.pem
  ln -sf /etc/ssl/certs/ca-certificates.crt "$rootfs_dir/etc/ssl/cert.pem"
}

main() {
  parse_args "$@"

  require_cmd docker
  require_cmd tar
  require_cmd wget

  if ! docker info >/dev/null 2>&1; then
    echo "Docker daemon is not reachable. Please start Docker and try again." >&2
    exit 1
  fi

  trap cleanup EXIT

  rm -rf "$WORK_DIR"
  mkdir -p "$WORK_DIR/rootfs"

  create_rootfs "$WORK_DIR/rootfs"
  if [[ "$INSTALL_CA" -eq 1 ]]; then
    install_ca_bundle "$WORK_DIR/rootfs"
  fi
  build_image "$WORK_DIR/rootfs"

  log "Done. Image available as: $IMAGE_NAME"
  log "Try: docker run --rm -it $IMAGE_NAME /bin/sh"
}

main "$@"
