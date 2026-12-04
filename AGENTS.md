# ai-kit repo rules

- Bash only, and it must run on bash 3.2 (macOS): no associative arrays, no `${v,,}`, no `mapfile`, no `sed -i` (use temp file + `mv`).
- Dependencies: bash, curl, jq, git. Nothing else.
- Before every commit: `bash -n lib/*.sh` and `bash tests/run.sh` must pass.
- Tests run with `HOME=$(mktemp -d)`; all paths derive from `$HOME`.
- Never overwrite a user file without a one-time `<file>.ai-kit-backup`.
- Keys: config mode 600, never on a command line.
- Public repo: no personal data (names, emails, hostnames, IPs, domains).
