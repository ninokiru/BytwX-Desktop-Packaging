# BytwX-Desktop-Packaging

Packaging, installation and distribution for the BytwX Desktop Environment.

## Responsibility

- Build infrastructure consumed by CI (shared CMake presets, toolchain pinning).
- Package generation for supported distributions.
- Installation images and session setup (systemd user units, session registration).
- Update channel definition and dependency management.
- Distribution compatibility layer; distribution-specific behavior must be
  isolated and documented here.

## Does NOT contain

- Any application or service logic.

## Cross-repo integration

Consumes **published tagged release artifacts** of the other four repositories —
never their unverified `main` state. A weekly scheduled workflow builds all repos
together to validate integration (root `ARCHITECTURE.md` §5.3).
