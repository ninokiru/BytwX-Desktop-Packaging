# Update System (M6.4)

- **Checking**: Software Center (M5.6) queries PackageKit `GetUpdates`
  periodically; user consent required for install — never auto-update.
- **Distro packages**: updates + rollback via the package manager history
  (apt/dnf transaction logs).
- **Flatpak**: built-in rollback (`flatpak update --commit=…`).
- **Config**: settings schema versioning (org.bytwx.Settings v1, M4.1) keeps
  user data forward-compatible; unknown keys are preserved, not dropped.
- **Version compatibility**: release notes publish the compatibility matrix
  (which tag of which repo works together — release.yml inputs).
- **Session safety**: previous session entry stays installed; units are
  atomic per-daemon.
