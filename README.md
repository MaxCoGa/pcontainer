# pcontainer

`pcontainer` builds minimal container images from scratch using a BusyBox binary.

### Requirements

- Docker
- Bash
- `tar`
- `wget` (required on the host to run the build script)

### Build

Make the script executable then run it. To enable HTTPS inside the built image (so `wget` works there), use `--install-ca`:

```bash
chmod +x scripts/build_busybox_image.sh
./scripts/build_busybox_image.sh --install-ca
```

By default this creates the image `pcontainer:busybox`.

You can override the CA bundle source:

```bash
./scripts/build_busybox_image.sh --install-ca --ca-bundle-url https://curl.se/ca/cacert.pem
```

### Run

```bash
docker run --rm -it pcontainer:busybox /bin/sh
```

### Optional flags

```bash
./scripts/build_busybox_image.sh \
  --image-name pcontainer:busybox-dev \
  --busybox-url https://busybox.net/downloads/binaries/1.35.0-x86_64-linux-musl/busybox \
  --work-dir .pcontainer-build \
  --save-dockerfile Dockerfile \
  --save-rootfs-tar rootfs.tar \
  --keep-workdir
```

If you save both files, you can build directly from project root:

```bash
docker build -f Dockerfile -t pcontainer:busybox-root .
```