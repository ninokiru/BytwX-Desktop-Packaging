# Debian packaging (M6.2)

Primary target format. One binary package per component built from the
unified build tree (integration.yml artifacts):

- `bytwx-designsystem` — QML modules + fonts + icons (arch: all-ish assets)
- `bytwx-platform-core` — daemons + user units (`/usr/lib/systemd/user/`)
- `bytwx-desktop` — `bytwx-shell`, wayland session entry, portal config
- `bytwx-applications` — the M5 app suite + .desktop entries
- `bytwx-session` — metapackage pulling all of the above

Rules:
- Package names/actions `org.bytwx.*` map 1:1 with the component layout
  (ARCHITECTURE.md §1); Lintian must pass for each package.
- Distribution-specific behavior is isolated here — never in components.
