# Compatibilidade e portabilidade

## Ambiente experimental

| Componente | Configuração |
| --- | --- |
| Sistema operacional | Ubuntu 24.04.5 LTS |
| Kernel | 7.0.0-113038-tuxedo |
| Docker Engine | 29.9.2 |
| Git | 2.43.0 |
| GitHub CLI | 2.45.0 |
| Docker Rootless | Utilizado no ambiente local |

## Matriz Python

| Versão | CI remoto |
| --- | --- |
| Python 3.12.16 | Validado |
| Python 3.13.18 | Validado |
| Python 3.14.10 | Validado |

A matriz saudável apresentou 15 testes aprovados
em cada versão, totalizando 45 combinações
teste/versão.

## Ferramentas

| Ferramenta | Versão |
| --- | --- |
| Flake8 | 7.5.0 |
| Pytest | 9.2.0 |
| Hadolint local | 2.14.0 |
| Actionlint local | 1.7.12 |
| Trivy | 0.70.0 |

## Portabilidade

| Ambiente | Estado |
| --- | --- |
| Ubuntu 24.04 LTS | Ambiente experimental |
| GitHub-hosted runners | CI validado |
| Debian 12 | Não validado |
| Ubuntu 26.04 LTS | Não validado para o laboratório |
| WSL2 | Não validado |
| Docker Desktop | Não validado |
| Podman | Não validado |
| ARM64 | Não validado |

A portabilidade para outros ambientes é um objetivo
do projeto, não uma compatibilidade presumida.

## Reprodutibilidade

Tags mutáveis de imagens, atualizações de pacotes,
bases de vulnerabilidades e runners hospedados podem
produzir resultados diferentes ao longo do tempo.

A reprodução deve registrar as versões efetivamente
utilizadas e preservar suas próprias evidências.

## Limitações documentais

A matriz Python local, o modo Rootless, o HTTP 200
do endpoint principal e a resposta de /metrics
foram relatados no experimento original.

A revisão posterior não localizou registros históricos
independentes suficientes para esses quatro controles.

Os quatro controles foram demonstrados em reproduções posteriores: Docker Rootless, matriz Python local (45/45), HTTP 200 e /metrics. Os registros históricos permanecem distintos. A automação JSON corrigida ainda requer regressão integrada.
