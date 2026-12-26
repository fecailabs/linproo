# linproo

linproo is a Linux privilege escalation enumerator for authorised security
assessments. It runs a set of offline, evidence-based checks against a live
system or a filesystem fixture and prints one finding per line, in plain text
or JSON.

## Features

- **suid** - finds setuid and setgid files under the scan root and flags every
  binary that is not on a known-benign allowlist (HIGH for setuid, MEDIUM for
  setgid).
- **cron** - parses `/etc/crontab` and `/etc/cron.d/*`, flags commands that
  live in a world-writable directory or world-writable script (HIGH), unquoted
  wildcards in commands (HIGH) and relative command paths (MEDIUM).
- **path** - inspects the `PATH` (or `--path` override), flags world-writable
  entries (HIGH), entries owned by non-root accounts (HIGH), `.` and empty
  entries (HIGH) and relative entries (MEDIUM).
- **caps** - lists file capabilities with `getcap -r`; privileged capability
  sets such as `cap_sys_admin` are MEDIUM, other capabilities LOW. If `getcap`
  is missing the section emits a LOW skip note.
- **services** - parses the passwd file for duplicate UID 0 accounts (HIGH),
  counts accounts with disabled login shells (LOW) and, with `--shadow`,
  flags accounts with an empty password hash (HIGH).
- **kernel** - reports the running kernel release and matches it against a
  static family table: pre-4.x and 4.x HIGH, 5.x MEDIUM, 6.x LOW.
- **worldwrite** - finds world-writable regular files, excluding the proc, sys,
  dev and run trees; files under `/etc` or `/usr` are HIGH, others LOW.

Every section accepts `--root` and `--proc` overrides so tests can run against
a fixture tree instead of the live system. Without overrides the live system is
scanned. The tests build their fixtures in `mktemp -d` directories and never
scan the running host.

## Install

```bash
git clone https://github.com/fecailabs/linproo && cd linproo
bin/linproo -h
```

Requirements: bash 4.4 or newer, GNU find, GNU sort, stat, awk and jq for the
JSON tests. `getcap` from libcap enables the caps section.

## Usage

```bash
bin/linproo all                       # every section against /
bin/linproo suid --root /mnt/target   # scan a mounted or extracted root
bin/linproo cron path --json          # two sections, JSON output
bin/linproo kernel --kernel 3.10.0-1160.el7
bin/linproo services --root / --shadow /etc/shadow
bin/linproo all --severity high -q
```

### Modes

| Mode         | Section | Description                                          |
|--------------|---------|------------------------------------------------------|
| `all`        | all     | run every section                                    |
| `suid`       | suid    | setuid and setgid binaries vs allowlist              |
| `cron`       | cron    | crontab and cron.d checks                            |
| `path`       | path    | PATH entry hygiene                                   |
| `caps`       | caps    | file capabilities via getcap                         |
| `services`   | services| passwd and shadow account checks                     |
| `kernel`     | kernel  | kernel family assessment                             |
| `worldwrite` | worldwrite | world-writable files                              |

Several modes can be combined in one run (`linproo suid cron --json`).

### Options

| Option           | Effect                                                      |
|------------------|-------------------------------------------------------------|
| `--root DIR`     | scan target root, default `/`                               |
| `--proc DIR`     | proc mount point used for pruning and kernel reads, default `/proc` |
| `--path PATH`    | PATH override for the path section, default environment PATH |
| `--kernel VER`   | kernel release override for the kernel section              |
| `--shadow FILE`  | shadow-like file for the services section                   |
| `--json`         | emit a single JSON document instead of text lines           |
| `--severity L`   | minimum severity to report: `low`, `medium` or `high`       |
| `-q`, `--quiet`  | suppress diagnostic output on stderr                        |
| `-h`, `--help`   | show help                                                   |
| `-V`, `--version`| print version                                               |

Exit codes: `0` success, `2` usage or validation error.

## Findings format

Text output uses one line per finding:

```
SEVERITY|SECTION|TITLE|EVIDENCE
```

Example:

```
HIGH|suid|Non-allowlisted setuid binary|path=/usr/local/bin/backup perms=4755 owner=root:root
```

Fields never contain pipes or line breaks. `--json` emits one document:

```json
{
  "tool": "linproo",
  "version": "0.1.0",
  "mode": "suid",
  "root": "/",
  "finding_count": 1,
  "findings": [
    {
      "severity": "HIGH",
      "section": "suid",
      "title": "Non-allowlisted setuid binary",
      "evidence": "path=/usr/local/bin/backup perms=4755 owner=root:root"
    }
  ]
}
```

Severities are HIGH, MEDIUM and LOW. LOW notes also report scan coverage (for
example that no crontab files were found). Findings are observational and use
generic, evidence-based wording; triage and exploitation decisions belong to
the assessor.

## Development

```bash
find bin lib tests -name "*.sh" -print0 | xargs -0 shellcheck -x
bash tests/runtests.sh
```

The test suite is deterministic and offline: each `tests/*.test.sh` builds a
fixture tree in a `mktemp -d` directory, plants owned files with `chmod`, runs
the scanner against `--root`/`--path`/`--kernel`/`--shadow` overrides and
asserts on the emitted finding lines with plain counters. JSON findings are
validated with `jq -e`. No test scans the live system.

## Scope

linproo is for authorised security testing and research. Only use it against
systems you own or are explicitly permitted to assess.

## License

MIT, see [LICENSE](LICENSE).
