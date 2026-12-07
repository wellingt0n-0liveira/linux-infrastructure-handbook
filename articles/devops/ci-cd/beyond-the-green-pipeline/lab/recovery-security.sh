#!/usr/bin/env bash
set -Eeuo pipefail
umask 077
[[ $# == 2 ]] || { echo 'Usage: script SOURCE_REPO NEW_PRIVATE_REPORT_DIR'; exit 2; }
validator=$(dirname "$(realpath "$0")")/validate-trivy.py
[[ -r $validator ]] || exit 2
repo=$(realpath "$1")
out=$(realpath -m "$2")
project=projetos/devops-professional/fase-4-cap-01
base=4cab9c0ca744704ebe85c7c2ce671bd83dc1fdfe
broken=f4a71d0cefe6b5e062bdd86b08a7f825d2750829
fixed=d192bc10104e07c4132c5628e01a11e50804cb61
for cmd in git docker tar python3 sha256sum timeout; do command -v "$cmd" >/dev/null; done
for commit in "$base" "$broken" "$fixed"; do git -C "$repo" cat-file -e "$commit:$project/Dockerfile"; done
[[ $(git -C "$repo" rev-parse "$base:$project") == $(git -C "$repo" rev-parse "$fixed:$project") ]] || { echo 'Recovered project differs from baseline'; exit 1; }
security=$(docker info --format '{{json .SecurityOptions}}')
[[ $security == *name=rootless* ]] || { echo 'Rootless required'; exit 1; }
mkdir -m 700 -- "$out"
work=$(mktemp -d)
name="lih-recovery-$(basename "$work" | tr -cd '[:alnum:]' | tr '[:upper:]' '[:lower:]')"
image="$name:local"
cleanup() {
  local rc=$? clean=0 id
  trap - EXIT
  set +e
  for id in $(docker ps -aq --filter "label=lih.run=$name"); do docker rm -fv "$id" >> "$out/cleanup.txt" 2>&1 || clean=1; done
  if docker image inspect "$image" >/dev/null 2>&1; then docker image rm "$image" >> "$out/cleanup.txt" 2>&1 || clean=1; fi
  rm -rf -- "$work" || clean=1
  printf 'execution_exit=%s\ncleanup_exit=%s\n' "$rc" "$clean" > "$out/status.txt"
  (cd "$out" && find . -maxdepth 1 -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS) || clean=1
  cat "$out/status.txt"
  (( rc == 0 && clean == 0 )) || exit 1
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
printf 'UTC=%s\nbase=%s\nbroken=%s\nfixed=%s\nsecurity=%s\n' "$(date -u +%FT%TZ)" "$base" "$broken" "$fixed" "$security" > "$out/metadata.txt"
for phase in broken fixed; do
  commit=${!phase}
  mkdir "$work/$phase"
  git -C "$repo" archive "$commit:$project" | tar --same-permissions -x -C "$work/$phase"
  rc=0
  timeout 600 docker run --rm --label "lih.run=$name" -v "$work/$phase:/src:ro" python:3.13-alpine sh -ec 'cp -R /src /tmp/app; cd /tmp/app; python --version; pip install -r requirements.txt -r requirements-dev.txt; python -m pytest -q' > "$out/$phase.txt" 2>&1 || rc=$?
  printf '%s_exit=%s\n' "$phase" "$rc" | tee -a "$out/test-status.txt"
  tail -n 8 "$out/$phase.txt"
  if [[ $phase == broken ]]; then
    [[ $rc == 1 ]]
    grep -Eq '1 failed, 14 passed' "$out/$phase.txt"
    grep -Eq '^FAILED tests/test_app.py::test_add_service' "$out/$phase.txt"
    grep -Fq 'assert 201 == 200' "$out/$phase.txt"
  else
    [[ $rc == 0 ]]
    grep -Eq '(^|[[:space:]])15 passed([[:space:],]|$)' "$out/$phase.txt"
  fi
done
timeout 900 docker build --pull --no-cache -t "$image" "$work/fixed" > "$out/build.txt" 2>&1
docker image inspect --format '{{.Id}}' "$image" > "$out/image-id.txt"
timeout 300 docker run --rm --label "lih.run=$name" --entrypoint python "$image" -c 'import os; assert os.getuid()==1000; open("/app/app.py").close(); print("UID=1000; app.py readable")' > "$out/image-access.txt"
timeout 300 docker save -o "$work/image.tar" "$image"
chmod 600 "$work/image.tar"
sha256sum "$work/image.tar" | cut -d ' ' -f1 > "$out/image-tar-sha256.txt"
rc=0
timeout 900 docker run --rm --label "lih.run=$name" -v "$work/image.tar:/scan/image.tar:ro" ghcr.io/aquasecurity/trivy:0.70.0 image --input /scan/image.tar --scanners vuln --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 --format json > "$out/trivy-report.json" 2> "$out/trivy-diagnostics.txt" || rc=$?
printf 'trivy_exit=%s\n' "$rc" | tee "$out/trivy-status.txt"
[[ $rc == 0 ]]
python3 "$validator" "$out/trivy-report.json" > "$out/trivy-validation.txt"
echo 'FAILURE / RECOVERY / SECURITY: PASS'
