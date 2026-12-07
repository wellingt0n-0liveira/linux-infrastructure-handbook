# Além do pipeline verde: construindo e testando a confiabilidade de um CI com GitHub Actions

*Da remediação de vulnerabilidades à simulação controlada de falhas.*

**Autor:** Wellington Oliveira\
**Projeto:** Linux Infrastructure Handbook\
**Categoria:** DevOps · DevSecOps · Engenharia de Infraestrutura\
**Data do experimento:** 6 de dezembro de 2026

[English](README.en.md)

---

![Capa do estudo de caso: Build, Break, Recover, Validate](diagrams/cover.svg)

## Resumo

Este estudo de caso investiga o comportamento de um pipeline de integração contínua diante de condições normais, problemas de segurança e falhas controladas.

A partir de uma aplicação Python disponibilizada pela formação DevOps Professional, da LINUXtips, foram realizadas validações locais, remediação de vulnerabilidades em uma imagem Docker e implementação de um workflow no GitHub Actions com testes em múltiplas versões do Python, mecanismos de cache e análise de segurança.

Os experimentos resultaram em:

- Os 15 testes passaram nas três versões avaliadas, totalizando 45 combinações teste/versão na validação local.
- Remediação das sete ocorrências HIGH identificadas pelo filtro de vulnerabilidades com correção disponível, associadas a três CVEs.
- Redução observada de 43,6% na duração do job Build + Trivy entre a primeira e a terceira execução.
- Detecção de uma falha intencional nas três versões do Python.
- Interrupção automática do job dependente.
- Recuperação do pipeline sem comprometer a branch principal.
- Aprovação em todos os testes da avaliação oficial MESA.

Os resultados demonstram o comportamento do CI nos cenários avaliados, mas não constituem uma garantia de segurança absoluta, disponibilidade ou prontidão para produção.

---

## 1. Um pipeline verde é suficiente?

Um pipeline de integração contínua terminou sua execução com sucesso. Todos os indicadores estão verdes, os testes passaram e a imagem Docker foi construída.

Mas isso significa que podemos confiar nele?

Durante um dos desafios da formação DevOps Professional, da LINUXtips, decidi explorar essa questão de maneira prática.

A proposta inicial consistia em implementar um pipeline de integração contínua para o Giropops Status, uma aplicação Python que utiliza Flask e Redis.

O workflow deveria realizar verificações de qualidade de código, testes automatizados, construção de uma imagem Docker e análise de vulnerabilidades.

Entretanto, cumprir esses requisitos deixaria algumas perguntas importantes sem resposta.

O que aconteceria se um teste falhasse? As demais versões do Python continuariam sendo avaliadas? A construção da imagem seria interrompida? O pipeline conseguiria se recuperar após a correção?

Essas perguntas transformaram um exercício de integração contínua em um estudo de caso sobre a confiabilidade de um pipeline.

O objetivo não era simplesmente fazer o CI funcionar, mas compreender seu comportamento quando algo desse errado.

## 2. Ambiente e metodologia experimental

O trabalho foi dividido entre três contextos de execução, cada um com uma finalidade específica.

| Contexto | Finalidade |
| --- | --- |
| Host Linux local | Desenvolvimento, versionamento, gerenciamento do Docker e coleta de evidências |
| Containers locais | Validação de dependências, testes Python, lint, análise de segurança e regressão funcional |
| Runners do GitHub Actions | Execução automatizada do CI, avaliação das dependências entre jobs, cache e recuperação |

Essa separação permitiu identificar problemas antes da publicação do workflow e, posteriormente, verificar se os comportamentos avaliados localmente também eram observados no ambiente remoto.

### Ambiente local

| Componente | Configuração |
| --- | --- |
| Sistema operacional | Ubuntu 24.04.5 LTS |
| Kernel | 7.0.0-113038-tuxedo |
| Docker Engine | 29.9.2 |
| Git | 2.43.0 |
| GitHub CLI | 2.45.0 |
| Docker Rootless | Habilitado |

O Docker Rootless foi utilizado para reduzir os privilégios do daemon e dos containers em relação ao host.

A configuração foi confirmada por meio do comando:

```bash
docker info --format '{{json .SecurityOptions}}'
```

Resultado:

```json
[
  "name=seccomp,profile=builtin",
  "name=rootless",
  "name=cgroupns"
]
```

Essa configuração reduz determinados riscos associados à execução de containers, mas não substitui outras medidas de segurança.

### Ferramentas de validação

| Ferramenta | Versão utilizada localmente |
| --- | --- |
| Flake8 | 7.5.0 |
| Pytest | 9.2.0 |
| Hadolint | 2.14.0 |
| Actionlint | 1.7.12 |
| Trivy | 0.70.0 |
| Python | 3.12, 3.13 e 3.14 |

No GitHub Actions, os jobs foram executados em runners hospedados pelo GitHub, utilizando `ubuntu-latest`.

A configuração Rootless do laboratório local não deve ser confundida com a configuração dos runners remotos.

Nos logs remotos, a matriz registrou Python 3.12.16, 3.13.18 e 3.14.10, com Pytest 9.2.0. O Flake8 7.5.0 foi declarado nas dependências de desenvolvimento. O Trivy remoto registrou a versão 0.70.0. A versão 2.14.0 do Hadolint refere-se à execução local; a versão do binário remoto não foi confirmada diretamente nos logs. O Actionlint foi utilizado localmente.

## 3. Antes de automatizar, compreender

Automatizar uma aplicação sem conhecer seu estado inicial pode dificultar a identificação da origem das falhas.

Por isso, antes de construir o workflow, realizei uma avaliação local da qualidade do código.

O Flake8 identificou duas ocorrências:

| Código | Problema |
| --- | --- |
| F401 | Importação não utilizada |
| F841 | Variável local atribuída, mas não utilizada |

A primeira correção consistiu na remoção de uma importação desnecessária.

Na segunda, em vez de simplesmente eliminar a variável não utilizada, aproveitei seu conteúdo para melhorar o teste responsável pela remoção de serviços.

```python
assert response.status_code == 200
assert "removido" in data["message"]
```

O teste passou a verificar não apenas o código HTTP, mas também parte do conteúdo da resposta.

Após as correções, o Flake8 retornou zero erros.

Essa etapa reforçou um princípio importante: um alerta de qualidade de código pode revelar uma oportunidade de melhorar a própria validação, e não apenas uma linha que precisa ser removida.

## 4. Compatibilidade não deve ser presumida

Uma aplicação que funciona em determinada versão do Python não necessariamente apresenta o mesmo comportamento em outras versões.

Para investigar essa possibilidade, os testes foram executados em containers descartáveis, evitando alterações nas dependências do host.

As versões Python 3.12, 3.13 e 3.14 constituíram o recorte de compatibilidade adotado neste experimento, em alinhamento com a proposta de validação em múltiplas versões do desafio. A seleção não pretende representar toda a faixa de versões potencialmente suportadas pela aplicação.

| Versão | Aprovados | Reprovados |
| --- | ---: | ---: |
| Python 3.12 | 15 | 0 |
| Python 3.13 | 15 | 0 |
| Python 3.14 | 15 | 0 |
| **Total** | **45** | **0** |

São 15 testes distintos executados em três ambientes, totalizando 45 combinações teste/versão bem-sucedidas.

Essa validação estabeleceu uma referência de comportamento antes da implementação da matriz no GitHub Actions.

Os resultados demonstram compatibilidade com os comportamentos cobertos pelos testes nas três versões avaliadas, não compatibilidade irrestrita com outras versões ou funcionalidades.

## 5. Segurança: o problema estava além do código

Com os testes aprovados, ainda existia uma questão importante: a imagem utilizada para executar a aplicação apresentava vulnerabilidades conhecidas?

Para responder a essa pergunta, construí a imagem Docker e submeti seu conteúdo ao Trivy.

A política de análise foi definida para reprovar imagens que apresentassem vulnerabilidades HIGH ou CRITICAL com correção disponível.

```bash
trivy image \
    --input giropops-status.tar \
    --scanners vuln \
    --severity HIGH,CRITICAL \
    --ignore-unfixed \
    --exit-code 1
```

O Trivy foi executado em um container local. A imagem analisada foi disponibilizada por meio de um arquivo TAR, evitando a necessidade de expor o socket do Docker ao scanner.

O resultado inicial apresentou sete ocorrências de vulnerabilidades HIGH, relacionadas a três CVEs distintas.

| CVE | Pacotes afetados | Ocorrências |
| --- | --- | ---: |
| CVE-2026-140044 | busybox, busybox-binsh, ssl_client | 3 |
| CVE-2026-107494 | libcrypto3, libssl3 | 2 |
| CVE-2026-124709 | libcrypto3, libssl3 | 2 |

O scanner retornou exit code 1.

As ocorrências identificadas estavam relacionadas a pacotes do sistema operacional da imagem. Nenhuma ocorrência correspondente ao filtro configurado foi identificada nas dependências Python analisadas.

Esse resultado demonstrou que uma aplicação pode passar em todos os testes automatizados e ainda apresentar problemas relevantes de segurança em seu ambiente de execução.

## 6. Remediar, não silenciar

![Comparação antes e depois da remediação: sete ocorrências HIGH reduzidas a zero](diagrams/vulnerability-remediation.svg)

Diante da reprovação do scanner, seria possível flexibilizar os critérios de segurança para obter uma execução bem-sucedida.

Essa abordagem, entretanto, esconderia o problema em vez de tratá-lo.

A decisão foi investigar os pacotes afetados e verificar a disponibilidade de versões corrigidas nos repositórios Alpine.

Em um container descartável, foram consultadas as versões disponíveis e simuladas as atualizações:

```bash
apk update

apk policy busybox busybox-binsh ssl_client libcrypto3 libssl3

apk upgrade --simulate
```

A simulação confirmou que as correções estavam disponíveis.

Para incorporar essas atualizações à imagem, foi acrescentada uma instrução ao Dockerfile:

```dockerfile
FROM python:3.13-alpine

RUN apk upgrade --no-cache
```

A atualização geral dos pacotes foi escolhida por sua simplicidade dentro do escopo do laboratório. Em produção, essa decisão exigiria controles adicionais de versionamento e reprodutibilidade.

Uma nova imagem foi construída com consulta à versão atual da imagem base e sem reutilização das camadas anteriores.

```bash
docker build --pull --no-cache \
    -t giropops-status:ci-remediated .
```

A comparação confirmou as versões atualizadas dos pacotes afetados.

| Pacote | Antes | Depois |
| --- | --- | --- |
| busybox | 1.37.0-r31 | 1.37.0-r32 |
| busybox-binsh | 1.37.0-r31 | 1.37.0-r32 |
| ssl_client | 1.37.0-r31 | 1.37.0-r32 |
| libcrypto3 | 3.5.9-r0 | 3.5.10-r0 |
| libssl3 | 3.5.9-r0 | 3.5.10-r0 |

A imagem remediada foi submetida à mesma política de segurança, sem alteração dos critérios de aprovação.

| Indicador | Original | Remediada |
| --- | ---: | ---: |
| Ocorrências HIGH | 7 | 0 |
| Ocorrências CRITICAL | 0 | 0 |
| Exit code do Trivy | 1 | 0 |
| Disk Usage | 92,9 MB | 105 MB |
| UID da aplicação | 1000 | 1000 |

A remediação eliminou todas as ocorrências inicialmente identificadas dentro do escopo configurado.

O resultado não representa ausência absoluta de vulnerabilidades, mas aprovação segundo a política utilizada e os dados disponíveis ao scanner naquele momento.

### O custo observado da remediação

A imagem remediada apresentou um aumento aproximado de 13% no indicador Disk Usage informado pelo Docker, passando de 92,9 MB para 105 MB.

Esse resultado introduz uma discussão de engenharia: melhorias de segurança podem vir acompanhadas de um aumento no tamanho da imagem e no espaço de armazenamento ocupado.

Como a reconstrução não foi realizada em condições que isolassem cada variável, não é possível atribuir todo o aumento exclusivamente à atualização dos pacotes.

O experimento não avaliou impactos sobre consumo de CPU, memória ou desempenho da aplicação.

## 7. A remediação não termina no scanner

A aprovação de uma imagem pelo Trivy não demonstra que a aplicação continua funcionando corretamente.

Atualizações de bibliotecas e componentes do sistema operacional podem introduzir incompatibilidades. Por isso, a imagem remediada foi submetida a uma regressão funcional.

Foi criado um ambiente temporário com a aplicação e uma instância Redis, conectadas por uma rede Docker dedicada.

A aplicação foi publicada exclusivamente na interface de loopback do host, evitando exposição desnecessária à rede externa.

| Verificação | Resultado |
| --- | --- |
| Comunicação com Redis | PONG |
| Endpoint `/health` | Healthy |
| Endpoint principal | HTTP 200 |
| Endpoint `/metrics` | Métricas disponíveis |
| Usuário da aplicação | UID 1000 |

O endpoint de saúde retornou:

```json
{
  "redis": "connected",
  "status": "healthy",
  "version": "1.0.0"
}
```

As verificações confirmaram que os comportamentos avaliados permaneceram funcionais após a remediação.

Somente então a imagem foi considerada adequada para prosseguir com a integração contínua.

## 8. Arquitetura do pipeline: decisões antes da configuração

![Arquitetura do CI: validações locais, lint e matriz Python, build e Trivy dependentes](diagrams/ci-architecture.svg)

Com o estado inicial conhecido e os problemas identificados tratados localmente, a próxima etapa foi automatizar as verificações no GitHub Actions.

A arquitetura foi organizada em três grupos:

- Lint com Flake8 e Hadolint.
- Testes automatizados em uma matriz Python.
- Construção da imagem Docker e análise de segurança com Trivy.

Cada decisão arquitetural procurou responder a uma necessidade específica do experimento.

### 8.1. Gatilhos e escopo

O repositório contém diferentes projetos e atividades da formação.

Para evitar execuções desnecessárias, o workflow foi configurado com filtros de caminhos, restringindo os eventos de push e pull request às alterações relacionadas ao capítulo e ao próprio workflow.

Também foi habilitado o `workflow_dispatch`, permitindo executar verificações sob demanda sem introduzir alterações artificiais no código.

### 8.2. Matriz de testes

A matriz foi utilizada para reproduzir, no ambiente remoto, o recorte de compatibilidade previamente avaliado no laboratório local.

```yaml
strategy:
  fail-fast: false
  matrix:
    python-version: ["3.12", "3.13", "3.14"]
```

A configuração `fail-fast: false` foi escolhida porque o objetivo era observar todas as versões, mesmo quando uma delas falhasse.

Assim, uma execução poderia fornecer um diagnóstico mais completo da compatibilidade, em vez de cancelar os demais testes após o primeiro erro.

### 8.3. Paralelismo e dependências

As verificações de lint e os testes automatizados são independentes. Executá-los em paralelo permite antecipar seus resultados.

A construção da imagem, entretanto, não deveria prosseguir se a qualidade do código ou os testes fossem reprovados.

Essa dependência foi estabelecida por meio de:

```yaml
build-scan:
  needs: [lint, testes]
```

A decisão reduz o processamento desnecessário de alterações que já apresentaram problemas nas etapas anteriores.

### 8.4. Princípio do menor privilégio

O workflow não precisava modificar o repositório, criar releases ou publicar pacotes.

Por isso, as permissões foram limitadas à leitura do conteúdo:

```yaml
permissions:
  contents: read
```

Essa configuração reduz os privilégios disponíveis ao token automático do GitHub Actions dentro do escopo do workflow.

### 8.5. Construção sem publicação

O objetivo do experimento era validar a construção da imagem e submetê-la ao Trivy, não testar sua distribuição ou consumo por outros sistemas.

```yaml
with:
  push: false
  pull: true
  load: true
```

A imagem foi disponibilizada localmente no runner para análise pelo scanner, sem publicação em um registry.

Essa escolha reduz o escopo operacional e elimina a necessidade de credenciais de publicação, mas significa que o estudo não comprova o fluxo de distribuição da imagem.

### 8.6. Segurança da cadeia de suprimentos

As Actions de terceiros utilizadas para Hadolint, Docker Buildx, Docker Build e Trivy foram referenciadas por hashes de commit.

A motivação foi reduzir o risco de alterações inesperadas nas referências utilizadas pelo workflow.

A fixação por SHA melhora o controle sobre a versão executada, mas não garante que seu conteúdo seja seguro. A revisão e atualização dessas dependências continuam necessárias.

As Actions oficiais utilizadas permaneceram referenciadas por versões principais, constituindo uma oportunidade de melhoria futura. A revisão não confirmou a correspondência entre a tag declarada v7.4.1 do Docker Build Push Action e o SHA utilizado; o hash permanece a referência efetiva do workflow.

### 8.7. Security gate

A política de segurança validada localmente foi incorporada ao workflow.

```yaml
with:
  scanners: vuln
  severity: HIGH,CRITICAL
  ignore-unfixed: true
  exit-code: "1"
  format: table
  output: trivy-report.txt
```

O objetivo era transformar a análise de vulnerabilidades em um critério efetivo de aprovação, e não apenas produzir um relatório informativo.

### 8.8. Relatórios e retenção

Para facilitar a investigação dos resultados, o relatório do Trivy foi disponibilizado no Job Summary e armazenado como artefato.

A retenção de sete dias foi adotada como uma janela de consulta compatível com o caráter temporário do laboratório.

Como esse período não garante preservação histórica, os relatórios relevantes também foram baixados e armazenados localmente.

Antes da publicação, o workflow foi validado com Actionlint, que retornou exit code 0.

## 9. Cache: medir antes de concluir

![Durações dos jobs nas três execuções saudáveis, com Build + Trivy de 55 a 31 segundos](diagrams/cache-performance.svg)

A repetição de downloads, instalação de dependências e construção de camadas pode aumentar o tempo de execução de um pipeline.

Para reduzir esse trabalho repetitivo, foram utilizados mecanismos de cache em três componentes:

| Componente | Finalidade |
| --- | --- |
| Pip | Reutilizar arquivos de dependências Python |
| Docker Buildx | Reutilizar camadas de construção |
| Trivy | Reutilizar o binário e dados do scanner |

Os logs das execuções remotas confirmaram a restauração dos caches e a reutilização de camadas Docker.

A comparação dos tempos foi realizada diretamente a partir dos metadados do GitHub Actions.

| Job | Run 1 | Run 2 | Run 3 |
| --- | ---: | ---: | ---: |
| Lint | 27s | 17s | 14s |
| Python 3.12 | 14s | 13s | 13s |
| Python 3.13 | 17s | 16s | 15s |
| Python 3.14 | 12s | 13s | 15s |
| Build + Trivy | 55s | 44s | 31s |
| **Acumulado** | **125s** | **103s** | **88s** |

Entre a primeira e a terceira execução, foram observadas as seguintes reduções:

- Build e Trivy: 43,6%.
- Tempo acumulado dos jobs: 29,6%.

Nem todos os jobs apresentaram melhorias. O teste do Python 3.14, por exemplo, passou de 12 para 15 segundos.

Esse comportamento reforça a necessidade de analisar o conjunto dos resultados, e não apenas os indicadores favoráveis.

Também é importante distinguir o tempo acumulado dos jobs da duração total do workflow, uma vez que existem etapas paralelas.

A utilização efetiva dos caches foi comprovada pelos logs. Entretanto, fatores como condições de rede, disponibilidade dos runners e serviços externos impedem atribuir toda a redução exclusivamente ao cache.

Os resultados representam observações experimentais, não um benchmark controlado.

A segunda execução registrou reutilização da camada `RUN apk upgrade --no-cache`. O ganho de desempenho não comprova atualização dos pacotes: o cache de build e a atualização da base de vulnerabilidades do scanner são mecanismos distintos. Uma política de reconstrução deve considerar ambos.

## 10. A prova de fogo: fazer o pipeline falhar

Depois de três execuções bem-sucedidas, seria possível considerar o trabalho concluído.

Entretanto, ainda faltava responder à pergunta que motivou este estudo de caso.

O pipeline saberia falhar pelo motivo certo?

Para investigar essa questão, foi criada uma branch experimental:

```bash
git switch -c teste-ci-quebrado
```

A branch isolada permitiu conduzir o experimento sem modificar diretamente a main.

A aplicação não foi alterada.

Em vez disso, modifiquei deliberadamente a expectativa de um teste automatizado responsável por verificar a criação de um serviço.

```diff
- assert response.status_code == 201
+ assert response.status_code == 200
```

A escolha dessa alteração permitiu produzir uma falha determinística, facilmente identificável e independente de condições externas.

O objetivo era avaliar o comportamento do pipeline diante de um teste reprovado, não introduzir um defeito real na aplicação.

### 10.1. Hipóteses do experimento

Antes da execução remota, foram estabelecidos os comportamentos esperados:

| Componente | Comportamento esperado |
| --- | --- |
| Lint | Aprovação |
| Python 3.12 | Reprovação |
| Python 3.13 | Reprovação |
| Python 3.14 | Reprovação |
| Build + Trivy | Não executado |
| Pipeline | Failure |
| Branch main | Preservada |

A validação local confirmou que a alteração não introduziu problemas de análise estática.

O Pytest, entretanto, apresentou:

```text
AssertionError: assert 201 == 200

1 failed, 14 passed
```

A alteração foi registrada em um commit específico:

```text
f4a71d0 test(giropops-status): introduce intentional CI failure
```

Em seguida, a branch foi publicada e um Pull Request foi aberto em direção à main.

## 11. Quando a falha representa sucesso

![Falha controlada nas três versões Python, build ignorado e recuperação posterior](diagrams/failure-recovery.svg)

A execução remota apresentou exatamente o comportamento esperado.

| Job | Resultado |
| --- | --- |
| Flake8 e Hadolint | Success |
| Python 3.12 | Failure |
| Python 3.13 | Failure |
| Python 3.14 | Failure |
| Build + Trivy | Skipped |
| Pipeline | Failure |

Os três ambientes Python executaram seus testes e identificaram a mesma incompatibilidade.

O lint permaneceu aprovado porque a alteração não representava um problema de análise estática.

O job de construção e análise da imagem não foi executado porque suas dependências haviam sido reprovadas.

O acompanhamento da execução por meio do GitHub CLI retornou exit code 1.

O experimento confirmou duas propriedades importantes da arquitetura:

- A configuração `fail-fast: false` permitiu observar os resultados das três versões do Python.
- A dependência estabelecida por `needs` impediu a execução do job de construção e análise da imagem.

Nesse cenário, um pipeline vermelho representou um resultado experimental bem-sucedido.

A falha também demonstrou a diferença entre análise estática e validação comportamental. Um código pode respeitar as regras de estilo e ainda apresentar resultados incompatíveis com as expectativas de seus testes.

O experimento não comprova, por si só, que um merge seria impedido. Essa garantia dependeria da configuração e validação de mecanismos como required status checks e proteção da branch principal.

## 12. Recuperar sem apagar o histórico

![Histórico Git da branch experimental, revert e main preservada sem merge](diagrams/git-timeline.svg)

Após comprovar o comportamento do pipeline diante da falha, era necessário restaurar o estado saudável.

O Git revert foi escolhido em vez de uma reescrita de histórico porque permite registrar a correção como uma nova operação, preservando a sequência do experimento.

```bash
git revert --no-edit f4a71d0
```

A operação gerou o commit:

```text
d192bc1 Revert "test(giropops-status): introduce intentional CI failure"
```

Como a reversão eliminou as diferenças de conteúdo entre a branch experimental e a main, foi utilizada uma execução manual do workflow para validar a recuperação sem depender dos filtros de caminhos do Pull Request.

```bash
gh workflow run fase-4-cap-01.yml \
    --ref teste-ci-quebrado
```

Todos os cinco jobs foram aprovados.

| Job | Resultado | Duração |
| --- | --- | ---: |
| Lint | Success | 19s |
| Python 3.12 | Success | 11s |
| Python 3.13 | Success | 11s |
| Python 3.14 | Success | 15s |
| Build + Trivy | Success | 31s |

O acompanhamento da execução por meio do GitHub CLI retornou exit code 0.

O tempo acumulado dos jobs foi de 87 segundos, contra 125 segundos na primeira execução saudável.

A recuperação comprovou o funcionamento do CI sobre o conteúdo restaurado. Entretanto, foi validada por `workflow_dispatch`, e não por um novo evento `pull_request`.

A igualdade entre o conteúdo recuperado e a branch principal foi confirmada posteriormente:

```bash
git diff --exit-code main d192bc1
```

Resultado:

```text
Diff - Exit code: 0
```

O Pull Request foi fechado sem merge, pois não existiam alterações funcionais a incorporar.

A branch experimental foi removida local e remotamente, e a branch principal permaneceu íntegra e sincronizada com o repositório remoto.

## 13. Resultados e rastreabilidade

As cinco execuções do GitHub Actions foram preservadas localmente, incluindo logs, metadados e os relatórios Trivy das quatro execuções bem-sucedidas.

| Experimento | Gatilho | Esperado | Obtido |
| --- | --- | --- | --- |
| Implementação inicial | Push | Success | Success |
| Validação de cache | Manual | Success | Success |
| Publicação do badge | Push | Success | Success |
| Falha intencional | Pull Request | Failure | Failure |
| Recuperação | Manual | Success | Success |

Todos os cinco experimentos apresentaram o comportamento esperado.

### Indicadores consolidados

| Indicador | Resultado |
| --- | --- |
| Testes distintos | 15 |
| Combinações teste/versão por matriz saudável | 45 |
| Versões Python avaliadas | 3 |
| Ocorrências HIGH remediadas no escopo do filtro | 7 de 7 |
| CVEs distintas tratadas | 3 |
| Comportamentos experimentais esperados | 5 de 5 |
| Redução observada no Build + Trivy | 43,6% |
| Redução acumulada inicial até recuperação | 30,4% |
| Integridade da branch principal | Preservada |

Após a validação final, o projeto foi submetido à avaliação oficial da plataforma MESA, da LINUXtips, sendo aprovado em todos os testes, conforme o resultado obtido pelo autor.

## 14. Limitações e oportunidades de melhoria

Os resultados obtidos devem ser interpretados dentro dos limites do experimento.

| Aspecto | Limitação ou melhoria proposta |
| --- | --- |
| Reprodutibilidade | Fixar imagens base por digest e controlar atualizações de pacotes |
| Cache de segurança | Garantir reconstruções periódicas que reexecutem as atualizações |
| Política Trivy | Acompanhar também vulnerabilidades sem correção disponível |
| Security gate remoto | Simular uma reprovação específica do Trivy no GitHub Actions |
| Proteção da main | Configurar e validar required status checks |
| Filtros de caminhos | Avaliar sua interação com verificações obrigatórias em Pull Requests |
| Recuperação | Testar também a recuperação automática por evento pull_request |
| Distribuição | Validar publicação e consumo da imagem em um registry |
| Cadeia de suprimentos | Ampliar a fixação por SHA para todas as Actions |
| Aplicação | Avaliar um servidor WSGI adequado para produção |
| Desempenho | Realizar benchmarks com maior amostragem e condições controladas |
| Portabilidade | Reproduzir o laboratório em outros ambientes Linux |
| Evidências | Manter registros sanitizados além da retenção dos artefatos |

Um aspecto particularmente importante é a interação entre cache e atualizações de segurança.

A reutilização de uma camada contendo `apk upgrade` pode impedir que novas correções sejam incorporadas à imagem. A configuração `pull: true`, isoladamente, não garante a reexecução de todas as instruções RUN.

Os filtros de caminhos também exigem atenção quando combinados com required status checks. Um workflow ignorado por esses filtros pode deixar uma verificação obrigatória em estado pendente, impedindo o merge de um Pull Request. Essa interação não foi avaliada neste experimento.

Também é necessário distinguir os experimentos de segurança realizados: a reprovação do Trivy foi comprovada localmente, enquanto a falha controlada no GitHub Actions foi provocada por um teste automatizado.

Validar uma reprovação do security gate diretamente no ambiente remoto constitui uma extensão futura deste trabalho.

Na revisão documental posterior, não foram localizados registros históricos independentes suficientes para comprovar a matriz Python local, o modo Rootless, o HTTP 200 do endpoint principal e a resposta de `/metrics`. Esses resultados originais permanecem como observações relatadas pelo autor. Os quatro controles foram posteriormente reproduzidos e documentados separadamente; consulte a seção seguinte e o registro da reprodução. Uma reprodução posterior não substitui a evidência histórica original.

Essas limitações não anulam os resultados. Elas delimitam o alcance das conclusões e estabelecem oportunidades concretas de evolução.

## Quando o próprio mecanismo de validação falha

![Three levels of reliability](diagrams/validation-reliability.svg)

[Registro da reprodução posterior](evidence/functional/reproduction.md).

*Quem valida o validador?*

Durante a reprodução local, o build foi concluído, mas o Python não conseguiu abrir `/app/app.py` (Errno 13). A aplicação encerrou com código 2. A versão 1.2 preservou explicitamente as permissões na extração e verificou a leitura pelo UID 1000. O health check, HTTP 200 e métricas passaram, com execução e cleanup retornando zero. Os modos anteriores não foram registrados, portanto não é possível atribuir a falha exclusivamente ao umask.

No experimento de recuperação, o Trivy 0.70.0 retornou zero e apresentou 15 alvos com zero achados no escopo HIGH/CRITICAL com correção disponível. A automação retornou 1 por exigir uma linha de total ausente na tabela. A revisão manual confirmou o controle experimental, sem alterar o registro da execução. O scanner alertou sobre SBOM de terceiros e ausência da versão Alpine na lista EOL. A correção passou a utilizar JSON e foi posteriormente aprovada na regressão integrada R05.

Um build bem-sucedido não garante disponibilidade; uma automação reprovada não implica necessariamente reprovação do sistema avaliado. Ferramentas de validação também precisam ser validadas.

A regressão integrada R05 foi concluída em 6 minutos e 35 segundos, com exit code 0 nas três etapas. A matriz Python registrou 45 combinações aprovadas; a regressão funcional, a falha controlada e a recuperação também foram aprovadas. O relatório JSON apresentou dois grupos de resultados, com 29 pacotes Alpine e 14 pacotes Python inventariados, sem achados HIGH/CRITICAL com correção disponível. Foram verificadas 39 referências SHA-256 dos registros experimentais.

**A confiabilidade não está na ausência de falhas, mas na capacidade de detectá-las, compreendê-las, corrigi-las e demonstrar a recuperação por meio de evidências verificáveis.**

---

## 15. Conclusão

A construção de um pipeline de integração contínua envolve mais do que organizar comandos em um arquivo YAML.

É necessário compreender o comportamento das ferramentas, estabelecer critérios de aprovação, investigar problemas e verificar se as decisões tomadas produzem os resultados esperados.

Neste estudo de caso, a implementação foi acompanhada por testes de compatibilidade, análise de segurança, remediação de vulnerabilidades, regressão funcional, observação de desempenho e simulação controlada de falhas.

O aspecto mais relevante não foi a quantidade de indicadores verdes.

Foi a capacidade de provocar uma falha previsível, observar suas consequências, confirmar a interrupção das etapas dependentes e recuperar o estado saudável sem comprometer a branch principal.

A confiabilidade de um pipeline não pode ser presumida a partir de uma execução bem-sucedida. Ela precisa ser investigada por meio de cenários que permitam observar seus comportamentos, inclusive diante de falhas.

Um pipeline que funciona quando tudo está certo é útil.

Um pipeline cujo comportamento conhecemos quando algo dá errado é um pipeline que começamos a compreender de verdade.

**Build. Break. Recover. Validate.**

---

## Apêndice A — Evidências experimentais

Os links abaixo apontam para as execuções originais, sujeitos à disponibilidade e às permissões do repositório. A consulta externa realizada durante a revisão não confirmou o acesso às cinco execuções nem ao Pull Request; isso não demonstra que os links estejam inválidos. Os resultados foram analisados a partir dos registros preservados localmente.

| Experimento | Evidência |
| --- | --- |
| Implementação inicial | [Run 47707556028](https://github.com/wellingt0n-0liveira/linuxtips-workspace/actions/runs/47707556028) |
| Validação de cache | [Run 47708370154](https://github.com/wellingt0n-0liveira/linuxtips-workspace/actions/runs/47708370154) |
| Publicação do badge | [Run 47708810428](https://github.com/wellingt0n-0liveira/linuxtips-workspace/actions/runs/47708810428) |
| Falha intencional | [Run 47709447268](https://github.com/wellingt0n-0liveira/linuxtips-workspace/actions/runs/47709447268) |
| Recuperação | [Run 47709832255](https://github.com/wellingt0n-0liveira/linuxtips-workspace/actions/runs/47709832255) |
| Pull Request experimental | [PR #1](https://github.com/wellingt0n-0liveira/linuxtips-workspace/pull/1) |

### Inventário das evidências preservadas

- Cinco logs de execução do GitHub Actions.
- Cinco arquivos JSON com metadados das execuções.
- Quatro relatórios Trivy provenientes do CI remoto.
- Dois relatórios Trivy provenientes das análises locais.
- Duas imagens Docker exportadas em formato TAR.
- Relatório consolidado da validação local.
- Relatório de validação final.
- Registro da operação de preservação das evidências.

A preservação local desses arquivos foi concluída com sucesso. A revisão identificou 19 evidências textuais candidatas, das quais cinco receberam sanitização seletiva. Os originais foram preservados.

A estratégia de publicação adota minimização de dados: logs completos, imagens TAR e relatórios internos permanecem privados. Apenas extratos técnicos necessários e relatórios selecionados serão disponibilizados após revisão específica. Os extratos não equivalem aos arquivos integrais. A auditoria automatizada não garante ausência de informações sensíveis.

## Apêndice B — Histórico Git

| Commit | Finalidade |
| --- | --- |
| [`b095ebf`](https://github.com/wellingt0n-0liveira/linuxtips-workspace/commit/b095ebff7b4ef1040ea02d2bdead13462efe0f8b) | Implementação do CI e remediação |
| [`4cab9c0`](https://github.com/wellingt0n-0liveira/linuxtips-workspace/commit/4cab9c0ca744704ebe85c7c2ce671bd83dc1fdfe) | Publicação do badge |
| [`f4a71d0`](https://github.com/wellingt0n-0liveira/linuxtips-workspace/commit/f4a71d0cefe6b5e062bdd86b08a7f825d2750829) | Introdução da falha controlada |
| [`d192bc1`](https://github.com/wellingt0n-0liveira/linuxtips-workspace/commit/d192bc10104e07c4132c5628e01a11e50804cb61) | Reversão da alteração experimental |

Os dois últimos commits pertenciam à branch experimental e não foram incorporados à main.

O commit final submetido à avaliação foi:

```text
4cab9c0ca744704ebe85c7c2ce671bd83dc1fdfe
```

## Referências técnicas

- [GitHub Actions](https://docs.github.com/en/actions)
- [Sintaxe dos workflows do GitHub Actions](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax)
- [Docker Rootless](https://docs.docker.com/engine/security/rootless/)
- [Docker Build Cache](https://docs.docker.com/build/cache/)
- [Trivy](https://trivy.dev/)
- [Pytest](https://docs.pytest.org/)
- [Flake8](https://flake8.pycqa.org/)
- [Hadolint](https://github.com/hadolint/hadolint)
- [Actionlint](https://github.com/rhysd/actionlint)
- [Git revert](https://git-scm.com/docs/git-revert)
- [LINUXtips](https://linuxtips.io/)
- [Docker — invalidação de cache](https://docs.docker.com/build/cache/invalidation/)
- [Docker — backend de cache GitHub Actions](https://docs.docker.com/build/cache/backends/gha/)
- [Trivy 0.70 — filtragem de vulnerabilidades](https://trivy.dev/docs/v0.70/configuration/filtering/)
- [Pytest — códigos de saída](https://docs.pytest.org/en/stable/reference/exit-codes.html)
- [GitHub Actions — uso seguro](https://docs.github.com/en/actions/reference/security/secure-use)
- [Hadolint 2.14.0](https://github.com/hadolint/hadolint/releases/tag/v2.14.0)
- [Actionlint 1.7.12](https://github.com/rhysd/actionlint/releases/tag/v1.7.12)
- [Pytest 9.2.0](https://pypi.org/project/pytest/9.2.0/)
- [Flake8 7.5.0](https://pypi.org/project/flake8/7.5.0/)
- [Trivy 0.70.0](https://github.com/aquasecurity/trivy/releases/tag/v0.70.0)

## Créditos e transparência

Este estudo de caso teve como ponto de partida um desafio da formação DevOps Professional, da LINUXtips.

A aplicação original e o material didático pertencem aos seus respectivos autores. As análises, validações, experimentos adicionais e decisões técnicas aqui documentadas representam o desenvolvimento deste estudo de caso.

O trabalho foi desenvolvido colaborativamente com o ChatGPT, utilizado como parceiro de planejamento, orientação técnica, revisão e organização editorial.

Os comandos, experimentos e validações foram executados pelo autor em seu ambiente real. Os resultados apresentados foram obtidos a partir das respectivas evidências experimentais.
