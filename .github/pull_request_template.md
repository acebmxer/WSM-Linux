## Summary

<!-- One or two sentences describing what this PR does and why. -->

## Type of change

<!-- Check all that apply -->

- [ ] Bug fix
- [ ] New feature or enhancement
- [ ] Packaging / release (AppImage, AUR, rpm, deb)
- [ ] Documentation
- [ ] Other: <!-- describe -->

## Checklist

Tick only what you actually did.

- [ ] This pull request targets the `dev` branch (not `main`)
- [ ] `cmake -B build -G Ninja && cmake --build build` builds without warnings from the changed files
- [ ] `ctest --test-dir build --output-on-failure` passes (needs `/dev/kvm`, a Vulkan GPU and a Wayland session; CI cannot run it)
- [ ] `shellcheck --severity=error` is clean for every changed shell script
- [ ] `CHANGELOG.md` has an entry under `## [Unreleased]` (skip for CI, templates and other repo plumbing)
- [ ] `README.md` / `docs/` updated if behaviour changed

## Testing done

<!-- What you ran, on which distro and GPU, and what you did not run. -->

## Related issues

<!-- Fixes # -->
