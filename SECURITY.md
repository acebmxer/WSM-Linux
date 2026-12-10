# Security policy

## Supported versions

| Version | Supported |
| --- | --- |
| Latest release | :white_check_mark: |
| Older releases | :x: |

WSML is pre-1.0. Fixes go into the next release rather than being
backported. Updates come from the
[latest release](https://github.com/acebmxer/WSM-Linux/releases/latest), which
carries the AppImage, `.rpm` and `.deb`, or the `wsml-bin` AUR package.

## Reporting a vulnerability

Report privately through GitHub, not in a public issue:

1. Open the [Security tab](https://github.com/acebmxer/WSM-Linux/security)
   of this repository.
2. Choose **Report a vulnerability**.
3. Describe the issue, how to reproduce it, and what an attacker gains.

Expect an acknowledgement within a few days. Please give a reasonable window
for a fix before disclosing publicly.

## Scope

In scope: the background service `wsmld` and its local HTTP API, including how
it rejects cross-site and DNS-rebinding requests; the localhost WebDAV server
and the shared-folder path checks (`~/Linux`); the key WSML uses to sign in to
the macOS runtime and how it is stored; what *Remove macOS support* deletes
and the checks around it; the AppImage, `.rpm`, `.deb` and `wsml-bin` AUR package
build and the checksums published with each release; anything that lets another program
or user on the machine run commands through WSML.

Out of scope: problems in QEMU, reims-vgpu, OpenCore, macOS or the Mac apps
themselves (report those to their own projects), and anything requiring an
attacker to already have your password or root.
