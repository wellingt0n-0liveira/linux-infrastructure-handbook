# Docker Cache: quando --no-cache não significa o que você imagina

**Linux Infrastructure Handbook | Technical Insight 001 | Wellington Oliveira**

[English](README.en.md)

`RUN apk upgrade --no-cache` garante que os pacotes sejam atualizados a cada build? Não. O BuildKit pode reutilizar o resultado de toda a instrução sem executar o apk.

## Experimento

Utilizei Docker Rootless 29.9.2 e Buildx 0.38.1 em Linux, com um marcador temporal gravado apenas quando RUN é executado.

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

O EXP-02 preservou o marcador e o BuildKit informou `CACHED` para RUN. EXP-03 e EXP-04 produziram novos marcadores. Os quatro inventários continham os mesmos 14 pacotes.

## Três mecanismos distintos

- `apk upgrade --no-cache`: evita utilizar um cache local persistente do apk.
- `docker build --no-cache`: não reutiliza resultados em cache das instruções de build.
- `docker build --pull`: solicita nova resolução das imagens referenciadas; conteúdo idêntico não precisa ser baixado novamente.

A etapa FROM apareceu como CACHED em EXP-03 e EXP-04. Isso não significa que RUN foi reutilizado. EXP-01 e EXP-02 também apresentaram digests iguais de manifesto e configuração da imagem, mas digests distintos de attestation e lista de manifestos. O ID final sozinho não permite determinar se RUN foi executado.

## Implicações operacionais

Use cache conscientemente. Uma reconstrução periódica pode utilizar `docker build --pull --no-cache -t minha-app .`, em conjunto com imagens base suportadas, análise de vulnerabilidades e testes. Para reprodutibilidade, gerencie explicitamente os digests da base e versões das dependências.

## Limitações

O primeiro build baixou a imagem base; os tempos são observações individuais, não um benchmark controlado. Não houve análise de vulnerabilidades. Alpine 3.20 é uma escolha experimental histórica, não uma recomendação para produção. Tags e repositórios mutáveis podem produzir resultados diferentes no futuro.

## Conclusão

Antes de utilizar --no-cache, pergunte: qual cache estou controlando?

Execução experimental por Wellington Oliveira; colaboração do ChatGPT no planejamento, automação e revisão editorial técnica.

![Cache mechanisms](diagrams/cache-mechanisms.svg)

[Lab](lab/README.md) · [Evidence](evidence/results.md) · [Beyond the Green Pipeline](../../../articles/devops/ci-cd/beyond-the-green-pipeline/README.md)

## References / Referências

- [Docker build cache invalidation](https://docs.docker.com/build/cache/invalidation/)
- [Docker build options](https://docs.docker.com/reference/cli/docker/buildx/build/)
- [Docker build attestations](https://docs.docker.com/build/metadata/attestations/)
- [Alpine package management](https://wiki.alpinelinux.org/wiki/Alpine_Package_Keeper)
