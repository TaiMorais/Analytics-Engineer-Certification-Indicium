# Adventure Works | Certificação Analytics Engineering Indicium

Este projeto transforma dados operacionais da Adventure Works em um modelo dimensional comercial no Databricks. O modelo sustenta análises de pedidos, unidades, receita, descontos e ticket médio para a área comercial. A reconciliação contábil usa como referência o faturamento bruto de 2011 de US$ 12.646.112,16.

## Arquitetura

- **Origem** — 14 tabelas de `fea_academy.adventure_works`, referenciadas exclusivamente via `source()`.
- **Bronze · staging** — 14 views por domínio, com projeção, tipagem e padronização inicial. Cada view preserva as linhas da respectiva fonte.
- **Silver · intermediate** — seis views que consolidam hierarquias e clientes, tratam a chave inválida de país, calculam valores por item e preparam as associações de motivo.
- **Gold · marts** — 10 tabelas para o Power BI. As três camadas usam o schema físico `fea_academy.analytics` e se distinguem por diretórios, prefixos e tags.
- **Power BI** — consome as tabelas de marts. A bridge propaga filtros por pedido e permite seleção simultânea de motivos.

## Execução no Windows

Use Python 3.12 e instale as dependências em `.venv` com `.venv\Scripts\python.exe -m pip install -r requirements.txt`. Configure apenas o perfil `adventure_works` em `%USERPROFILE%\.dbt\profiles.yml` com catálogo `fea_academy`, schema `analytics`, host e HTTP Path do warehouse. A credencial deve ser lida de `DATABRICKS_TOKEN` pelo perfil. Mantenha o perfil e as credenciais fora do Git. O perfil precisa de leitura na origem e permissão de criação no destino.

```powershell
.venv\Scripts\dbt.exe --profile adventure_works debug
.venv\Scripts\dbt.exe --profile adventure_works parse
.venv\Scripts\dbt.exe --profile adventure_works compile
.venv\Scripts\dbt.exe --profile adventure_works run
.venv\Scripts\dbt.exe --profile adventure_works test --select 'source:*' --indirect-selection cautious
.venv\Scripts\dbt.exe --profile adventure_works test --select tag:bronze --indirect-selection empty
.venv\Scripts\dbt.exe --profile adventure_works test --select tag:silver --indirect-selection empty
.venv\Scripts\dbt.exe --profile adventure_works test --select tag:gold --indirect-selection empty
.venv\Scripts\dbt.exe --profile adventure_works test
.venv\Scripts\dbt.exe --profile adventure_works docs generate
.venv\Scripts\dbt.exe --profile adventure_works show --select validate_sales --limit 20 --output json
.venv\Scripts\dbt.exe --profile adventure_works docs serve
```

O teste de origem de `person_countryregion.countryregioncode` deve emitir uma advertência pela chave nula de Namibia. Os demais testes de integridade e reconciliação usam severidade de erro. Para conferir os totais anuais, os líderes e a seleção de múltiplos motivos, execute o SQL de `target/compiled/adventure_works/analyses/validate_sales.sql` no warehouse após a compilação.

## Qualidade de código

Da raiz do projeto, com o perfil `adventure_works` e o ambiente virtual configurados, execute:

```powershell
.venv\Scripts\python.exe -m pip check
.venv\Scripts\sqlfluff.exe lint models tests analyses
.venv\Scripts\dbt.exe --profile adventure_works compile
.venv\Scripts\python.exe scripts/lint_macro_sql.py
.venv\Scripts\pre-commit.exe validate-config
```

O SQLFluff usa o dialeto Databricks e renderiza as referências pelo templater dbt. As macros são verificadas por meio do SQL que geram, incluindo os testes genéricos compilados. O pre-commit também confere sintaxe YAML, espaços, fim de arquivo e padrões de chaves privadas. Após habilitar o hook com `pre-commit install` no ambiente ativado, rode `pre-commit run --all-files` para verificar os arquivos versionados.

## Organização

| Caminho | Conteúdo |
|---|---|
| `models/staging/source.yml` | Fontes Raw/Landing e testes de chaves e relacionamentos |
| `models/staging/` | Projeções tipadas por domínio |
| `models/intermediate/` | Qualidade, enriquecimento e cálculos financeiros |
| `models/marts/` | Dimensões, fato e bridge para consumo analítico |
| `tests/` | Testes de negócio e reconciliação |
| `macros/` | Chaves determinísticas e testes genéricos de unicidade, volumetria, grão e conversão |
| `scripts/` | Lint do SQL compilado das macros de teste |
| `analyses/` | Consultas de validação analítica |
| [notebooks](notebooks/exploratory_data_analysis.ipynb) | Análise exploratória original |
| [Regras de negócio](docs/business_rules.md) | Definições de indicadores e decisões de tratamento |
| [Modelo dimensional](docs/dimensional_model.md) | Grãos, chaves, fontes e diagrama Mermaid |
| [Modelo Power BI](docs/power_bi_model.md) | Importação, relacionamentos e medidas DAX |
| [Auditoria inicial](docs/audit_initial.md) | Foto anterior com tipos, testes e SQL integral |
| [Auditoria de campos](docs/field_quality_audit.md) | Contagens observadas e tratamentos por entidade |
| [Relatório técnico](docs/technical_report.md) | Inventário, linhagem e testes da implementação final |
| [Matriz de avaliação](docs/evaluation_checklist.md) | Evidências dos 12 critérios oficiais |
| [Plano de Git e PR](docs/git_delivery_plan.md) | Branch, commits propostos e descrição do PR |
