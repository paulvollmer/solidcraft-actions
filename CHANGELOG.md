# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-12-15

### Added

- Composite action that installs `solidcraft-cli` from a `tangency-labs/solidcraft` release and adds it to `PATH`.
- `version` input, defaulting to `latest`. A leading `v` is accepted. `latest` is resolved with the `token` input, which defaults to `github.token`.
- `version` and `bin` outputs. `version` is the installed release without a leading `v`. `bin` is the absolute path of the executable.
- SHA-256 verification against `SHA256SUMS.txt` before the archive is extracted into the runner tool cache.
- Linux x64, Linux ARM64, macOS x64, and macOS ARM64 runners.

[Unreleased]: https://github.com/paulvollmer/solidcraft-actions/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/paulvollmer/solidcraft-actions/releases/tag/v1.0.0
