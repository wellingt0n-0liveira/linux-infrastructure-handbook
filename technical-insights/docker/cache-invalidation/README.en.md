# Docker Cache: When No Cache Does Not Mean No Cache

**Linux Infrastructure Handbook | Technical Insight 001 | Wellington Oliveira**

[Português](README.md)

Does `RUN apk upgrade --no-cache` guarantee that packages are refreshed on every build? No. BuildKit can reuse the result of the entire instruction without invoking apk.

## Experiment

I used Docker Rootless 29.9.2 and Buildx 0.38.1 on Linux, with a timestamp written only when RUN executes.

```dockerfile
FROM alpine:3.20

RUN apk upgrade --no-cache \
    && date -u +%Y-%m-%dT%H:%M:%SZ \
        > /build-timestamp.txt
```

| Experiment | Build flags | Seconds | UTC (2026-12-11) | RUN cached |
|---|---|---:|---|---|
| EXP-01 | `--no-cache` | 41 | 01:15:15 | No |
| EXP-02 | default | 12 | 01:15:15 | Yes |
| EXP-03 | `--no-cache` | 13 | 01:16:07 | No |
| EXP-04 | `--pull --no-cache` | 11 | 01:16:31 | No |

EXP-02 retained the timestamp and BuildKit reported `CACHED` for RUN. EXP-03 and EXP-04 produced new timestamps. All four inventories contained the same 14 packages.

## Three distinct mechanisms

- `apk upgrade --no-cache`: avoids using a persistent local apk cache.
- `docker build --no-cache`: bypasses cached build instruction results.
- `docker build --pull`: requests fresh resolution of referenced images; identical content need not be downloaded again.

The FROM step was marked CACHED in EXP-03 and EXP-04. This does not mean RUN was cached. EXP-01 and EXP-02 also had identical image manifest and configuration digests but distinct attestation and manifest-list digests. The final image ID alone is not a reliable indicator of RUN execution.

## Operational implications

Use cache deliberately. A scheduled refresh may use `docker build --pull --no-cache -t my-app .`, alongside supported base images, vulnerability scanning and tests. For reproducibility, manage base digests and dependency versions explicitly.

## Limitations

The first build downloaded the base image; the timings are individual observations, not a controlled benchmark. No vulnerability scan was performed. Alpine 3.20 is a historical experimental choice, not a production recommendation. Mutable tags and repositories may yield different results in future runs.

## Conclusion

Before using --no-cache, ask: which cache am I controlling?

Experimental execution by Wellington Oliveira; ChatGPT collaborated on planning, automation and technical editing.

![Cache mechanisms](diagrams/cache-mechanisms.svg)

[Lab](lab/README.md) · [Evidence](evidence/results.md) · [Beyond the Green Pipeline](../../../articles/devops/ci-cd/beyond-the-green-pipeline/README.md)

## References / Referências

- [Docker build cache invalidation](https://docs.docker.com/build/cache/invalidation/)
- [Docker build options](https://docs.docker.com/reference/cli/docker/buildx/build/)
- [Docker build attestations](https://docs.docker.com/build/metadata/attestations/)
- [Alpine package management](https://wiki.alpinelinux.org/wiki/Alpine_Package_Keeper)
