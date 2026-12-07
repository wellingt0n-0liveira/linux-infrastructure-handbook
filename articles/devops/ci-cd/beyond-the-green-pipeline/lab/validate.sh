#!/usr/bin/env bash
set -Eeuo pipefail
umask 077
[[ $# == 2 ]] || { echo 'Usage: validate.sh SOURCE_REPO NEW_REPORT_DIR'; exit 2; }
lab=$(dirname "$(realpath "$0")")
repo=$(realpath "$1")
out=$(realpath -m "$2")
for phase in matrix functional recovery-security; do bash -n "$lab/$phase.sh"; done
mkdir -m 700 -- "$out"
failed=0
for phase in matrix functional recovery-security; do
  rc=0
  bash "$lab/$phase.sh" "$repo" "$out/$phase" || rc=$?
  printf '%s_exit=%s\n' "$phase" "$rc" | tee -a "$out/status.txt"
  if (( rc != 0 )); then failed=1; break; fi
  (cd "$out/$phase" && sha256sum -c SHA256SUMS) || { failed=1; break; }
done
printf 'integrated_exit=%s\n' "$failed" | tee -a "$out/status.txt"
exit "$failed"
