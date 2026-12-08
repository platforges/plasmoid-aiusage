# Repository Guidelines

## Project Structure

- `main.go` starts the Go daemon and CLI. `internal/app/` wires dependencies, `internal/cmd/` defines commands, `internal/engine/` fetches usage, and `internal/bus/` publishes it over D-Bus.
- `plasmoid/contents/` holds the Plasma 6 widget's QML and configuration. Go tests sit beside their packages. Qt Quick tests live in `test/qml/`.
- `build/package/` holds systemd and D-Bus service files. `docs/` contains the Hugo site and screenshots, and `tools/docgen/` generates the CLI reference.

## Build and Development

Use Go as pinned in `go.mod` and Task 3.x. Widget development requires Plasma 6.3+ and Qt 6 tooling.

- `task build` writes `bin/plasmoid-aiusage`. `task run` starts the daemon in the foreground.
- `task update` reinstalls the widget and daemon from the checkout. `task demo` stops the user service and replays canned widget states.
- `task check` runs formatting, Go and QML tests and linters, and policy and dependency checks. `task docs:serve` previews the Hugo site.

## Coding Style

Use tabs in Go and four spaces in QML. Use PascalCase for QML components and lower camel case for IDs and properties. `task fmt` runs gofumpt, goimports, and betteralign. Preserve copyright and SPDX headers, and add a `doc.go` for new packages. Regenerate mocks with `task mocks` after interface changes and the CLI reference with `task docs` after CLI changes.

## Testing

Use testify and the lowest test tier that proves the behavior. Put unit tests in `<file>_test.go`, integration tests in `<package>_integration_test.go`, and QML tests in `test/qml/tst_*.qml`. Use temporary directories, local HTTP test servers, and a private D-Bus session. `task test` enables race detection and requires 80% total coverage. Use `task qmltest` for widget tests and `task fuzz` for fuzz targets.

## Commits and Pull Requests

Use Conventional Commits such as `fix(plasmoid): show available usage limits`. Keep each PR focused. Explain the problem and change, link the issue it closes, and update docs when behavior or settings change. Run `task check` before committing. See [CONTRIBUTING.md](CONTRIBUTING.md) for tool setup and review requirements.

## Provider Data and D-Bus

Treat provider files as read-only. Never refresh, log, or persist access tokens. Keep polling in the daemon. Update the daemon, widget, and architecture docs together when changing the D-Bus `Snapshot` or `Settings` schema.
