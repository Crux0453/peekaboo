#!/usr/bin/env bash
# Local and CI secret gate. Findings are always fully redacted.
set -euo pipefail
root="$(git rev-parse --show-toplevel)"
cd "$root"
config="$root/.security/gitleaks.toml"
scanner="${GITLEAKS_BIN:-gitleaks}"
mode="${1:-staged}"
scan() { "$scanner" "$@" --redact=100 --no-banner --config "$config" --exit-code 1; }
case "$mode" in
  staged) scan git . --pre-commit --staged ;;
  tree) scan dir . ;;
  message) scan stdin ;;
  ci)
    scan dir .
    head="${SECRET_SCAN_HEAD:-$(git rev-parse HEAD)}"
    base="${SECRET_SCAN_BASE:-}"
    [[ "$head" =~ ^[0-9a-f]{40}$ ]] || { echo 'Invalid scan head' >&2; exit 2; }
    if [[ "$base" =~ ^[0-9a-f]{40}$ ]] && [[ "$base" != 0000000000000000000000000000000000000000 ]]; then
      range="$base..$head"
    else
      # The complete current tree is already scanned above. Do not exempt new commits.
      range="-1 $head"
    fi
    scan git . --log-opts="$range"
    git log --format=%B $range | scan stdin
    ;;
  *) echo 'Use staged, tree, message or ci' >&2; exit 2 ;;
esac
