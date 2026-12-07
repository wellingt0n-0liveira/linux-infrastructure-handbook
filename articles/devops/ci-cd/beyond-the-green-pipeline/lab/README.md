# Laboratório de reprodução LIH

Scripts originais de automação, sem redistribuição da aplicação
LINUXtips. Requer repositório autorizado, Docker Rootless,
Git, Bash, GNU tar, Python 3 e acesso aos registries.

## Componentes

- `matrix.sh`: matriz Python 3.12, 3.13 e 3.14.
- `functional.sh`: regressão funcional da aplicação.
- `recovery-security.sh`: falha controlada, recuperação e segurança.
- `validate-trivy.py`: validação estruturada do relatório JSON.
- `validate.sh`: orquestração da regressão integrada.

## Execução

Executar somente mediante autorização, em ambiente Docker Rootless,
com acesso ao repositório original autorizado.

    bash lab/validate.sh REPO NOVO_RELATORIO

Substituir os argumentos pelos caminhos reais. Não reutilizar
diretórios de relatório. A porta TCP 15000 deve estar disponível.
Os relatórios integrais devem permanecer privados.

## Validação operacional

A regressão R05, realizada em 7 de dezembro de 2026 (UTC),
foi concluída em 395 segundos, com exit code integrado 0.

- Matriz Python: 45/45.
- Regressão funcional: aprovada.
- Falha controlada: 1 failed, 14 passed.
- Recuperação: 15 passed.
- Trivy e validador JSON: aprovados.
- Cleanup: exit 0 nas três etapas.
- Integridade dos registros: 39/39.

Consulte o [registro de reprodução](../evidence/functional/reproduction.md).

## Limitações

As imagens e a base de vulnerabilidades são mutáveis.
A política Trivy considera HIGH/CRITICAL com correção disponível.
O validador JSON aceita campos ausentes de vulnerabilidades
conforme a representação esperada de resultados vazios.
Sua aprovação não constitui prova independente de cobertura absoluta.

A validação operacional foi realizada no ambiente do autor.
Não representa garantia de portabilidade universal ou prontidão
para produção.

O histórico das falhas anteriores permanece preservado.
Não alterar os registros experimentais originais.
