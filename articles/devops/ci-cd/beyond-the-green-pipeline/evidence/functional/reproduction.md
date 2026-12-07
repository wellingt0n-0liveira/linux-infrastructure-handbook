# Reprodução posterior — dezembro de 2026

Registro derivado das saídas apresentadas pelo autor, não dos arquivos brutos. Não substitui o histórico.

| Execução | Resultado | Exit execução | Exit cleanup | Hashes conferidos pelo autor |
| --- | --- | ---: | ---: | ---: |
| v1.0 | Matriz 45/45; falha funcional | 1 | 0 | 7/7 |
| v1.1 | Permission denied em app.py | 1 | 0 | 11/11 |
| v1.2 | PONG, health OK, HTTP 200, metrics, UID 1000 | 0 | 0 | 20/20 |
| Recuperação e segurança v1 | Falha esperada, recuperação e Trivy exit 0 | 1 | 0 | 13/13 |

Referência funcional: `4cab9c0ca744704ebe85c7c2ce671bd83dc1fdfe`.
Falha: `f4a71d0cefe6b5e062bdd86b08a7f825d2750829`.
Recuperação: `d192bc10104e07c4132c5628e01a11e50804cb61`.

A extração com preservação de permissões resultou em diretório 775 e app.py 664; o diretório temporário externo permaneceu 700. UID 1000 conseguiu ler o arquivo. A hipótese de influência do umask não foi isoladamente comprovada.

Na execução histórica R04, 14 testes passaram e um falhou conforme esperado; após reversão, 15 passaram. Trivy 0.70.0 reportou zero achados HIGH/CRITICAL corrigíveis em 15 alvos (Alpine 3.24.4 e 14 alvos Python). A base foi atualizada. Avisos sobre SBOM de terceiros e lista EOL limitam a análise. O grep exigia uma linha ausente da tabela; a aprovação do scanner foi manual. O exit global 1 permanece registrado. Naquele momento, o novo validador JSON ainda requeria execução real.

51 verificações de integridade foram relatadas; 15 referências SHA-256 selecionadas dos 51 registros privados estão vinculadas ao manifesto de proveniência. Não constitui garantia de autenticidade ou segurança absoluta.


## R05 — Regressão integrada

- Início UTC: 2026-12-07T01:35:08Z.
- Fim UTC: 2026-12-07T01:41:43Z.
- Duração: 395 segundos.
- Ambiente: Docker Rootless, seccomp e cgroup namespace.
- Matriz Python: 45/45 combinações aprovadas.
- Pytest por versão: 1,21 s; 1,00 s; 1,16 s.
- Redis: PONG; health: healthy; HTTP: 200.
- Métricas: validação aprovada; UID: 1000.
- Falha controlada: 14 passed, 1 failed; exit 1.
- Recuperação: 15 passed; exit 0.
- Trivy: exit 0; validador JSON aprovado.
- SchemaVersion: 2.
- os-pkgs/alpine: 29 pacotes, zero achados filtrados.
- lang-pkgs/python-pkg: 14 pacotes, zero achados filtrados.
- Execução e cleanup: exit 0 nas três etapas.
- Orquestrador: exit 0.
- Integridade: 39/39 registros conferidos pelo autor.
- Inventário R05: 43 arquivos, incluindo três manifestos e o status integrado.

A política do scanner permanece restrita a HIGH/CRITICAL
com correção disponível. As quantidades de pacotes coincidem
com as observadas em R04, mas não demonstram igualdade
de todas as versões ou cobertura absoluta.

O inventário privado acumulado das reproduções contém
94 arquivos, com 32 referências SHA-256 selecionadas
no manifesto. Os arquivos brutos permanecem privados.
Os hashes foram fornecidos pelo autor, não recalculados
independentemente a partir dos registros privados nesta revisão.
