# Tempos observados no CI

Durações em segundos.

| Job | Run 1 | Run 2 | Run 3 | Recuperação |
| --- | ---: | ---: | ---: | ---: |
| Lint | 27 | 17 | 14 | 19 |
| Python 3.12 | 14 | 13 | 13 | 11 |
| Python 3.13 | 17 | 16 | 15 | 11 |
| Python 3.14 | 12 | 13 | 15 | 15 |
| Build + Trivy | 55 | 44 | 31 | 31 |
| Acumulado | 125 | 103 | 88 | 87 |

Reduções observadas: Build + Trivy 43,6%; acumulado 29,6%; acumulado inicial até recuperação 30,4%. Soma dos jobs não equivale ao tempo total do workflow. Cache não isolado como variável causal.

Registro derivado de revisão histórica, não extração automática nem nova execução. Fontes privadas e hashes registrados no manifesto.
