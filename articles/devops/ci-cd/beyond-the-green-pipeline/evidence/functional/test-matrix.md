# Matriz de testes

| Run ID | Python 3.12 | Python 3.13 | Python 3.14 |
| --- | --- | --- | --- |
| 47707556028 | 15/15 | 15/15 | 15/15 |
| 47708370154 | 15/15 | 15/15 | 15/15 |
| 47708810428 | 15/15 | 15/15 | 15/15 |
| 47709447268 | 14/15 | 14/15 | 14/15 |
| 47709832255 | 15/15 | 15/15 | 15/15 |

15 testes distintos; 225 combinações acumuladas, 222 aprovadas e três reprovações intencionais do mesmo teste em versões diferentes.

Redis PONG, health check e UID 1000 possuem registros preservados. HTTP 200, /metrics e matriz local foram relatados originalmente; posteriormente demonstrados em [reprodução independente do histórico](reproduction.md), com 45/45 combinações locais aprovadas.

Registro derivado de revisão histórica, não extração automática nem nova execução. Fontes privadas e hashes registrados no manifesto.
