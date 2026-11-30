# Plano de versionamento da entrega

A auditoria encontrou a branch `main`, o remote `origin` apontando para o repositório GitHub do projeto e um único commit anterior, `81deddb` (Initial commit). A implementação estava no diretório de trabalho, incluindo arquivos ainda não rastreados. O GitHub CLI não foi localizado no PATH.

Proponho uma branch `feature/certification-dbt` baseada em `main` e um PR de entrega para `main`. Os grupos abaixo refletem o trabalho existente. Uma branch única mantém a revisão da modelagem e da validação financeira no mesmo PR.

| Ordem | Mensagem de commit proposta | Arquivos |
|---|---|---|
| 1 | `chore: configure dbt project and development checks` | `dbt_project.yml`, `requirements.txt`, `.gitignore`, `.sqlfluff`, `.sqlfluffignore`, `.pre-commit-config.yaml` |
| 2 | `feat: implement sales transformations and dimensional model` | `models/`, `macros/` |
| 3 | `test: reconcile sales totals and analytical references` | `tests/`, `analyses/`, `scripts/` |
| 4 | `docs: document dimensional model and certification evidence` | `README.md`, `docs/`, notebook original em `notebooks/` |

Para revisão manual após autorizar a operação:

```bash
git switch -c feature/certification-dbt
git add -- dbt_project.yml requirements.txt .gitignore .sqlfluff .sqlfluffignore .pre-commit-config.yaml
git diff --cached --check
git commit -m "chore: configure dbt project and development checks"
git add -- models macros
git diff --cached --check
git commit -m "feat: implement sales transformations and dimensional model"
git add -- tests analyses scripts
git diff --cached --check
git commit -m "test: reconcile sales totals and analytical references"
git add -- README.md docs notebooks/exploratory_data_analysis.ipynb
git diff --cached --check
git commit -m "docs: document dimensional model and certification evidence"
git log --oneline main..HEAD
```

Quando houver autorização explícita de publicação, o comando é `git push -u origin feature/certification-dbt`. Em seguida, abra um PR no GitHub com base `main` e origem `feature/certification-dbt`, copiando a descrição abaixo.

## Descrição proposta do PR

**Título** — Adequa o projeto dbt Adventure Works aos critérios da certificação Indicium

**Contexto** — A entrega transforma as 14 tabelas analíticas Raw do Databricks em um modelo dimensional para o Power BI e reconcilia o faturamento auditado.

**Implementação** — Organiza staging, intermediate e marts, documenta as fontes, formaliza chaves substitutas e estrangeiras, valida os campos e calcula as métricas financeiras por item. Inclui a bridge de pedido e motivo, diagramas editáveis e o lint SQLFluff.

**Decisões** — Chaves determinísticas, métricas monetárias em decimal e um schema de destino validado. A advertência de Namibia é tratada antes do consumo. As tabelas Gold recebem novas chaves. Atualize os relacionamentos no Power BI conforme o [guia semântico](power_bi_model.md).

**Validações e resultados** — Consulte a [matriz de avaliação](evaluation_checklist.md) e o [relatório técnico](technical_report.md) para os comandos executados e resultados observados no Databricks.

- [ ] Revisar os arquivos staged e confirmar a ausência de credenciais.
- [ ] Conferir o diagrama, as chaves e a migração dos relacionamentos Power BI.
- [ ] Conferir o resultado do teste de US$ 12.646.112,16 em 2011.
- [ ] Verificar testes dbt e lint registrados no relatório.
- [ ] Revisar a sequência de commits e a descrição do PR antes de publicar.

A criação da branch, os commits e a abertura do PR dependem da autorização de versionamento. Push e merge exigem autorização explícita.
