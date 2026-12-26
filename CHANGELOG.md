# Changelog

## 0.1.0 - 2026-12-26

Initial release.

- Dispatcher `bin/linproo` with modes `all`, `suid`, `cron`, `path`, `caps`,
  `services`, `kernel`, `worldwrite` and options `--root`, `--proc`, `--path`,
  `--kernel`, `--shadow`, `--json`, `--severity`, `-q`.
- Finding lines in `SEVERITY|SECTION|TITLE|EVIDENCE` format plus JSON output.
- Fixture-based scanning through `--root` and `--proc` overrides so every
  scanner is testable offline.
- Eleven deterministic offline test files under `tests/` with a shared assert
  helper and runner.
