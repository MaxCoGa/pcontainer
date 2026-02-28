# pcontainer

`pcontainer` is a lightweigth container images from scratch.

### Requirements

- Docker
- Bash
- `tar`
- `wget`

### Build

```bash
chmod +x scripts/build_busybox_image.sh
./scripts/build_busybox_image.sh
```

By default, this creates image `pcontainer:busybox`.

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


## Use the container

```bash
docker run --rm -it pcontainer:busybox /bin/sh
```