# Changelog

All notable changes to this project are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html). Add new entries
under **[Unreleased]** as work lands; move them into a versioned section when a
release is cut. The history starts at the first Linux release (0.3.0); earlier
versions belong to the original Windows project.

## [Unreleased]

### Added

- `.rpm` and `.deb` packages: each release also attaches `wsml-<version>-1.x86_64.rpm`
  and `wsml_<version>-1_amd64.deb`, so Fedora and Debian/Ubuntu can install WSML
  with `dnf install` or `apt install`. Each holds the release AppImage at
  `/opt/wsml`, plus a `wsml` command, an application menu entry, the icon, and
  the licence and notice files, and declares the system libraries WSML uses as
  dependencies. They refuse to install on a system with glibc older than 2.43,
  which the AppImage's QEMU needs. When WSML was installed from a package,
  *Remove macOS support* now ends with that package manager's remove command
  (`sudo dnf remove wsml`, `sudo apt remove wsml`) instead of always showing `pacman`. Fixes #2.
- The README has a License section: Apache License 2.0, with pointers to
  `NOTICE`, `THIRD_PARTY_NOTICES.md` and `LICENSES/third-party/` for the
  bundled components.

### Fixed

- Opening WSML right after *Remove macOS support* starts a fresh setup. For
  about 20 seconds after the removal it showed the removal page again and then
  stopped working, which looked as if WSML had to be downloaded or reinstalled.
  The background service now quits as soon as the result has been shown, and
  a new WSML window waits for it to go before starting a fresh one. Fixes #5.
- QEMU starts on systems that do not ship OpenSSL 4 (Fedora 44, Ubuntu 26.04,
  Debian unstable). The libraries bundled in the AppImage took priority over
  the system's, so the bundled `libspice-server`, built against OpenSSL 4,
  stopped QEMU with "cannot open shared object file: libssl.so.4". A bundled
  library is now used only when the system has none of that name. The AppImage
  also bundles `libsasl2.so.3`, which Debian and Ubuntu name `libsasl2.so.2`. Fixes #3.
- Setup now says why creating the macOS runtime failed. It showed a generic
  network or disk hint even when the real cause was `qemu-img` failing to load
  `libbz2.so.1.0` on Fedora 45; the last `reims-ctl:` reason is now shown and
  the generic hint only appears when the tool gave none.
- The AppImage bundles the libraries `qemu-img` and `qemu-system-aarch64` need,
  not only those of `qemu-system-x86_64`, and includes `bz2` and `jpeg` whose
  names differ between distributions, so setup no longer fails on a system
  without them.

## [0.3.1] - 2026-12-03

### Fixed

- Setup no longer fails at 96% on "First sign-in". The runtime's network, which
  carries the SSH port WSML signs in through, is turned on before the first
  sign-in boot instead of after it, and a retried setup that already finished
  the Recovery pass goes straight to sign-in.
- Signing in to the runtime uses only WSML's own key. With several keys loaded
  in `ssh-agent`, the server cut the connection ("Too many authentication
  failures"), which stopped setup at 96% and window streaming from connecting.
- The setup page no longer freezes on its last percent when the background
  service goes away; it says so and keeps retrying.
- The setup page shows the done screen, not the welcome screen, once setup has
  finished.

### Changed

- The README explains how GPU acceleration works and lists the CI and AUR
  packaging.

## [0.3.0] - 2026-12-02

### Added

- The Linux port: the `wsmld` background service, the GTK and WebKitGTK
  manager window, the Wayland and Vulkan window compositor, the KVM and QEMU
  runtime on `reims-vgpu`, and the single-file AppImage.
- **Remove macOS support** (Settings → Troubleshooting, or from the setup
  window). It deletes only what WSML created, never follows symbolic links,
  keeps the files in the shared folder and the build outputs of a source
  checkout, and needs `REMOVE` typed to confirm. `wsml uninstall --dry-run` previews it.
- A release workflow: pushing a `v*` tag builds the AppImage in a clean Arch
  Linux container, publishes it on GitHub Releases and updates the `wsml-bin`
  AUR package.

### Changed

- The interface is calmer and cheaper to draw: no backdrop blur, and
  decorative animations are off by default.
- `reims-vgpu` is pinned to the tested commit.

### Fixed

- Setup no longer hangs at 92%. First boot is detected by disk growth settling
  plus a lit screen, and a finished install resumes there after a restart.
  Setup can be cancelled, including its `reims-ctl` child processes.
- `wsmld` no longer crashes when a primary-selection clipboard offer is
  destroyed.

### Security

- Cross-site and DNS-rebinding requests to the local API are rejected, and the
  unchecked `/api/provision/delete` endpoint is gone.
