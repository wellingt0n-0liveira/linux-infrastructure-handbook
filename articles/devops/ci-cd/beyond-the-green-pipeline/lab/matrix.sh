#!/usr/bin/env bash
set -Eeuo pipefail
umask 077
[[ $# == 2 ]] || { echo 'Usage: matrix.sh SOURCE_REPO NEW_REPORT_DIR'; exit 2; }
repo=$(realpath "$1")
out=$(realpath -m "$2")
commit=4cab9c0ca744704ebe85c7c2ce671bd83dc1fdfe
project=projetos/devops-professional/fase-4-cap-01
for cmd in git docker tar timeout sha256sum; do command -v "$cmd" >/dev/null; done
security=$(docker info --format '{{json .SecurityOptions}}')
[[ $security == *name=rootless* ]] || exit 2
git -C "$repo" cat-file -e "$commit:$project/Dockerfile"
mkdir -m 700 -- "$out"
work=$(mktemp -d)
run="lih-matrix-${work##*.}"
finish() {
  local rc=$? clean=0 ids id
  trap - EXIT
  set +e
  ids=$(docker ps -aq --filter "label=lih.run=$run") || clean=1
  for id in $ids; do docker rm -fv "$id" >> "$out/cleanup.txt" 2>&1 || clean=1; done
  rm -rf -- "$work" || clean=1
  printf 'execution_exit=%s\ncleanup_exit=%s\n' "$rc" "$clean" > "$out/status.txt"
  (cd "$out" && sha256sum -- *.txt > SHA256SUMS) || clean=1
  (( rc == 0 && clean == 0 )) || exit 1
}
trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
printf 'UTC=%s\ncommit=%s\nsecurity=%s\n' "$(date -u +%FT%TZ)" "$commit" "$security" > "$out/metadata.txt"
git -C "$repo" archive "$commit:$project" | tar --same-permissions -x -C "$work"
for version in 3.12 3.13 3.14; do
  timeout 600 docker run --rm --label "lih.run=$run" -v "$work:/src:ro" "python:$version-alpine" sh -ec 'cp -R /src /tmp/app; cd /tmp/app; python --version; pip install -r requirements.txt -r requirements-dev.txt; python -m pytest -q' > "$out/python-$version.txt" 2>&1
  grep -Eq '(^|[[:space:]])15 passed([[:space:],]|$)' "$out/python-$version.txt"
  tail -n 2 "$out/python-$version.txt"
done
echo 'MATRIX: PASS'
