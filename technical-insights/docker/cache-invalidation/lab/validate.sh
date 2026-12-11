#!/usr/bin/env bash
set -euo pipefail
umask 077
src=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
docker info --format '{{json .SecurityOptions}}' | grep -q '"name=rootless"'
out=$(mktemp -d "$HOME/lih-ti001-reproduction.XXXXXXXX")
prefix="lih-ti001-repro-${out##*.}"
images=()
cleanup() {
    local rc=$? image
    trap - EXIT
    for image in "${images[@]}"; do
        if docker image inspect "$image" >/dev/null 2>&1; then
            docker image rm "$image" || rc=1
        fi
    done
    printf 'Evidence: %s\n' "$out"
    exit "$rc"
}
trap cleanup EXIT
mkdir "$out/context"
cp "$src/Dockerfile" "$out/context/"
run() {
    local exp=$1 image start
    shift
    image="$prefix:$exp"
    if docker image inspect "$image" >/dev/null 2>&1; then return 1; fi
    images+=("$image")
    start=$SECONDS
    docker build --progress=plain -t "$image" "$@" "$out/context" 2>&1 | tee "$out/$exp.log"
    echo "$((SECONDS-start))" > "$out/$exp.seconds"
    docker run --rm --network none "$image" cat /build-timestamp.txt > "$out/$exp.timestamp"
    docker run --rm --network none "$image" apk info -v | LC_ALL=C sort > "$out/$exp.packages"
}
run exp01 --no-cache
sleep 2
run exp02
sleep 2
run exp03 --no-cache
sleep 2
run exp04 --pull --no-cache
cmp "$out/exp01.timestamp" "$out/exp02.timestamp"
for pair in 'exp02 exp03' 'exp03 exp04'; do
    read -r a b <<< "$pair"
    if cmp -s "$out/$a.timestamp" "$out/$b.timestamp"; then exit 1; fi
done
for exp in exp01 exp02 exp03 exp04; do
    step=$(awk '/^#[0-9]+ .*RUN apk upgrade/ {print $1; exit}' "$out/$exp.log")
    test -n "$step"
    if grep -q "^$step CACHED" "$out/$exp.log"; then
        test "$exp" = exp02
    else
        test "$exp" != exp02
    fi
    if cmp -s "$out/exp01.packages" "$out/$exp.packages"; then
        echo "$exp packages: identical to exp01"
    else
        echo "$exp packages: different from exp01"
    fi
done
echo 'TI-001 REPRODUCTION: PASS'
