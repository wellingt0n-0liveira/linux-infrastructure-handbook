# Falha controlada e recuperação

Run 47709447268, pull_request, commit f4a71d0cefe6b5e062bdd86b08a7f825d2750829.

```diff
- assert response.status_code == 201
+ assert response.status_code == 200
```

Teste tests/test_app.py::test_add_service: 14 aprovados e um reprovado em cada versão. Lint aprovado; Build + Trivy ignorado.

Recuperação: run 47709832255, workflow_dispatch, commit d192bc10104e07c4132c5628e01a11e50804cb61; cinco jobs aprovados. PR fechado sem merge. Não demonstra bloqueio de merge nem recuperação por novo evento pull_request.

Reprodução posterior: Python 3.13, falha específica `test_add_service` (14 aprovados, um reprovado, exit 1), seguida de 15 aprovados (exit 0). Ver [registro de reprodução](../functional/reproduction.md).

Registro derivado de revisão histórica, não extração automática nem nova execução. Fontes privadas e hashes registrados no manifesto.
