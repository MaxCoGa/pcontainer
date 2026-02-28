# Third-Party Notices

This project includes third-party software and resources.

## BusyBox

- Component: BusyBox
- Homepage: https://busybox.net/
- Upstream source repository: https://git.busybox.net/busybox/
- Source tarball (1.35.0): https://busybox.net/downloads/busybox-1.35.0.tar.bz2
- Binary URL currently used by the build script:
  - https://busybox.net/downloads/binaries/1.35.0-x86_64-linux-musl/busybox
- License: GNU General Public License, version 2 (GPL-2.0)

### Notes

- The build script currently downloads a prebuilt BusyBox binary and packages it into the image rootfs.
- For distributions, ensure recipients can obtain the complete corresponding source for the BusyBox binary used.
- You may choose to mirror/pin exact BusyBox source and checksum artifacts for reproducibility and compliance workflows.
