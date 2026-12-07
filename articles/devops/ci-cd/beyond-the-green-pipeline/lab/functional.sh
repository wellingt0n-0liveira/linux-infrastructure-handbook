#!/usr/bin/env bash
set -Eeuo pipefail
umask 077
repo=${1:?Informe o repositorio autorizado}
report=${2:?Informe um diretorio novo para evidencias}
commit=4cab9c0ca744704ebe85c7c2ce671bd83dc1fdfe
project=projetos/devops-professional/fase-4-cap-01
port=${LIH_PORT:-15000}
[[ $port =~ ^[0-9]{1,5}$ ]] && (( 10#$port >= 1024 && 10#$port <= 65535 )) || exit 2
for cmd in docker git tar curl python3 sha256sum mktemp ss; do command -v "$cmd" >/dev/null; done
[[ $(docker context show) == rootless ]] || { echo 'Contexto rootless requerido nesta reproducao'; exit 2; }
docker info --format '{{json .SecurityOptions}}' | grep -q 'name=rootless'
[[ -z $(ss -H -ltn "sport = :$port") ]] || { echo 'Porta ocupada'; exit 2; }
git -C "$repo" cat-file -e "$commit:$project/Dockerfile"
mkdir -m 700 -- "$report"
report=$(realpath "$report")
work=$(mktemp -d)
run="lih-func-${work##*.}"
run=${run,,}
net=$run-net
redis=$run-redis
app=$run-app
image=$run:local
net_id= redis_id= app_id= built=0
finish() {
  rc=$?; trap - EXIT; set +e; cleanup=0
  for id in "$app_id" "$redis_id"; do
    [[ -n $id ]] || continue
    docker logs "$id" > "$report/$id.log" 2>&1
    docker inspect --format '{{json .State}}' "$id" > "$report/$id.state.json" 2>&1
    docker rm -f -v "$id" >> "$report/cleanup.txt" 2>&1 || cleanup=1
  done
  if [[ -n $net_id ]]; then docker network rm "$net_id" >> "$report/cleanup.txt" 2>&1 || cleanup=1; fi
  if (( built )); then docker image rm "$image" >> "$report/cleanup.txt" 2>&1 || cleanup=1; fi
  rm -rf -- "$work" || cleanup=1
  printf 'execution_exit=%s\ncleanup_exit=%s\n' "$rc" "$cleanup" > "$report/status.txt"
  (cd "$report" && find . -maxdepth 1 -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS) || rc=1
  cat "$report/status.txt"
  (( rc == 0 && cleanup == 0 )) || exit 1
}
trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
printf 'commit=%s\nrun=%s\nport=%s\n' "$commit" "$run" "$port" > "$report/metadata.txt"
docker info --format '{{json .SecurityOptions}}' > "$report/docker-security.txt"
# Preserve Git archive modes inside the private temporary directory.
git -C "$repo" archive "$commit" "$project" | tar --same-permissions -x -C "$work"
stat -c '%a %n' "$work" "$work/$project" "$work/$project/app.py" > "$report/source-modes.txt"
docker build --pull --no-cache --label "lih.run=$run" -t "$image" "$work/$project" > "$report/build.txt" 2>&1 || { tail -n 30 "$report/build.txt"; exit 1; }
built=1
# Verify access as the configured runtime user before provisioning services.
docker run --rm --network none --label "lih.run=$run" --entrypoint python "$image" -c 'import os,stat; print("uid",os.getuid()); print("app.py mode",oct(stat.S_IMODE(os.stat("/app/app.py").st_mode))); assert os.getuid()==1000; open("/app/app.py","rb").close(); print("app.py readable")' > "$report/image-access.txt" 2>&1 || { cat "$report/image-access.txt"; exit 1; }
net_id=$(docker network create --label "lih.run=$run" "$net")
redis_id=$(docker run -d --name "$redis" --label "lih.run=$run" --network "$net" redis:7-alpine)
ready=0
for ((i=0;i<30;i++)); do
  if [[ $(docker exec "$redis_id" redis-cli ping 2>/dev/null || true) == PONG ]]; then ready=1; break; fi
  sleep 1
done
(( ready )) || { echo 'Redis timeout'; exit 1; }
echo PONG | tee "$report/redis.txt"
app_id=$(docker run -d --name "$app" --label "lih.run=$run" --network "$net" -e "REDIS_HOST=$redis" -e REDIS_PORT=6379 -e APP_PORT=5000 -p "127.0.0.1:$port:5000" "$image")
docker port "$app_id" > "$report/ports.txt"
ready=0
for ((i=0;i<30;i++)); do
  [[ $(docker inspect --format '{{.State.Running}}' "$app_id") == true ]] || break
  if docker exec "$app_id" python -c 'import urllib.request; print(urllib.request.urlopen("http://127.0.0.1:5000/health",timeout=2).read().decode())' > "$report/internal-health.txt" 2>> "$report/internal-errors.txt"; then ready=1; break; fi
  sleep 1
done
(( ready )) || { echo 'Falha na prontidao interna'; exit 1; }
base="http://127.0.0.1:$port"
ready=0
for ((i=0;i<30;i++)); do
  if curl --noproxy '*' -fsS --connect-timeout 2 --max-time 5 "$base/health" -o "$report/health.txt" 2>> "$report/http-errors.txt"; then ready=1; break; fi
  sleep 1
done
(( ready )) || { echo 'Health interno OK; falha no acesso pelo host'; exit 1; }
python3 - "$report/health.txt" <<'PY'
import json,sys
with open(sys.argv[1]) as f: data=json.load(f)
assert data['status']=='healthy' and data['redis']=='connected',data
print('Health: OK')
PY
code=$(curl --noproxy '*' -sS --max-time 10 -o /dev/null -w '%{http_code}' "$base/")
printf '%s\n' "$code" | tee "$report/http-status.txt"
[[ $code == 200 ]]
curl --noproxy '*' -fsS --max-time 10 "$base/metrics" -o "$report/metrics.txt"
grep -q '^# TYPE ' "$report/metrics.txt"
grep -q '^python_info{' "$report/metrics.txt"
docker exec "$app_id" id -u | tee "$report/uid.txt"
[[ $(cat "$report/uid.txt") == 1000 ]]
echo 'VALIDACAO FUNCIONAL: OK'
