# Contributing to WSML

Thank you for taking the time to contribute!

## Issues

Use the issue templates: **Bug report** or **Feature request**. Security
problems go through the Security tab instead; see [SECURITY.md](SECURITY.md).

Problems that come from the Metal-to-Vulkan translation itself (a Mac app
drawing wrongly, a missing Metal feature) are best checked against
[reims-vgpu](https://github.com/steelbrain/reims-vgpu) first.

## Development setup

WSML is C++20 built with CMake and Ninja, plus a web interface in
`src/wsm-manager` shown in a GTK3 + WebKitGTK window. The README's
[System Requirements](README.md#system-requirements) and
[Building from Source](README.md#building-from-source) list what to install.
Then:

```
bash packaging/build-reims-linux.sh
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build -j
```

## Before opening a pull request

The same checks CI runs. The first two need a container tool (Podman or Docker).
The first builds every target on a clean Arch Linux, the system the release is
built on; the second builds the `.rpm` and `.deb` on Fedora and checks them.
Neither changes your tree:

```
podman run --rm -v "$PWD:/src:ro" archlinux:latest bash /src/packaging/ci/build-check-arch.sh
podman run --rm -v "$PWD:/src:ro" fedora:latest bash /src/packaging/ci/check-packages-fedora.sh
bash packaging/ci/check-fallback-libs.sh
shellcheck --severity=error packaging/*.sh packaging/ci/*.sh packaging/aur/*.sh packaging/appimage/*.sh src/wsm-guest-agent/install-in-guest.sh src/wsm-guest/provision/wsm-offline-setup.sh
for f in src/wsm-manager/*.js; do node --check "$f"; done
```

The test program (`wsm_core_tests`) is built by CI but not run there: it needs
`/dev/kvm`, `/dev/udmabuf`, a Vulkan GPU and a Wayland session. Run it on your
own machine:

```
ctest --test-dir build --output-on-failure
```

GitHub's CodeQL code scan also runs in CI; you do not need to run it.

Every user-facing change gets an entry in `CHANGELOG.md` under
`## [Unreleased]` (`### Added` / `### Changed` / `### Fixed`, newest first).
CI, templates and other repo plumbing get none.

## Commit messages

[Conventional Commits](https://www.conventionalcommits.org/): `feat:`, `fix:`,
`docs:`, `test:`, `refactor:`, `chore:`.

## Submitting a pull request

All work lands on the `dev` branch first. `main` only receives release pull
requests from `dev`, which the maintainer opens, so please never target `main`.

1. Fork the repository and create a branch from `dev`.
2. Make your changes and run the checks above.
3. Open a pull request against `dev` (choose `dev` as the base branch on
   GitHub), filling in the PR template. A pull request opened against `main`
   will be retargeted to `dev` before it is merged.

For larger changes it is worth opening an issue first to discuss the approach.
