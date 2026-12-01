# Financial Analytics

Pipeline de Engenharia de Dados e Business Intelligence que transforma a amostra financeira da Microsoft em um Data Warehouse PostgreSQL e em um dashboard interativo no Power BI.

O projeto demonstra um fluxo completo de portfólio: ingestão de Excel, camadas RAW e STAGING, qualidade de dados com Python/Pandas, modelagem estrela em SQL, consultas analíticas e visualização com Power BI e DAX.

## Objetivo

Centralizar dados financeiros em uma estrutura reproduzível e confiável para responder a perguntas sobre receita, lucro, margem, desempenho comercial e impacto de descontos. A separação em camadas reduz o acoplamento entre a fonte e o relatório e permite reconciliar os indicadores antes do consumo analítico.

## Resultados em destaque

| Indicador | Resultado validado |
|---|---:|
| Registros tratados | 700 |
| Receita total | 118.726.350,26 |
| Lucro total | 16.893.702,26 |
| Margem de lucro | 14,23% |
| Unidades vendidas | 1.125.806,00 |

Os valores são calculados a partir da fonte e reconciliados por SQL; não estão fixados no pipeline.

## Tecnologias

- Python e Pandas para extração, transformação e validação;
- SQLAlchemy e Psycopg para conexão com PostgreSQL;
- PostgreSQL e SQL para persistência, modelagem e análise;
- Power BI Desktop e DAX para modelo semântico e visualização;
- Git e GitHub para versionamento e publicação do portfólio.

## Arquitetura

```mermaid
flowchart LR
    A[Excel<br/>Financial Sample.xlsx]
    B[Python<br/>Extração e carga]
    C[(PostgreSQL<br/>RAW)]
    D[Pandas<br/>Transformação e qualidade]
    E[(PostgreSQL<br/>STAGING)]
    F[(Data Warehouse<br/>Modelo estrela)]
    G[Power BI<br/>Dashboard]

    A --> B --> C --> D --> E --> F --> G
```

- `raw`: fotografia dos dados extraídos, com nomes de colunas padronizados.
- `staging`: dados limpos, tipados e submetidos às regras de qualidade.
- `dw`: dimensões e fato prontas para consultas analíticas e Power BI.

A explicação detalhada das transformações e validações está em [docs/arquitetura.md](docs/arquitetura.md).

## Modelagem dimensional

```mermaid
flowchart TB
    P[dw.dim_produto] --> F[dw.fato_vendas]
    C[dw.dim_pais] --> F
    S[dw.dim_segmento] --> F
    T[dw.dim_tempo] --> F
```

| Tabela | Conteúdo |
|---|---|
| `dw.dim_produto` | Catálogo de produtos. |
| `dw.dim_pais` | Países das operações. |
| `dw.dim_segmento` | Segmentos comerciais. |
| `dw.dim_tempo` | Data, dia, mês, trimestre e ano. |
| `dw.fato_vendas` | Unidades, preços, vendas brutas, descontos, receita, custo e lucro. |

As dimensões possuem relacionamento de um para muitos com a fato. A classificação `faixa_desconto` é armazenada diretamente em `dw.fato_vendas`. Receita e lucro são somas dos respectivos campos; a margem é a razão entre lucro total e receita total.

## Estrutura do projeto

```text
financial-analytics/
├── data/
│   └── raw/Financial Sample.xlsx
├── docs/
│   ├── arquitetura.md
│   ├── dashboard_comercial.png
│   ├── dashboard_rentabilidade.png
│   └── dashboard_visao_geral.png
├── etl/
│   ├── extract.py
│   ├── load.py
│   ├── test_connection.py
│   └── transform.py
├── powerbi/
│   └── financial_dashboard.pbix
├── sql/
│   ├── 00_create_schemas.sql
│   ├── 01_create_dw.sql
│   ├── 02_populate_dw.sql
│   ├── 03_validate_dw.sql
│   └── 04_analytics.sql
├── .env.example
├── .gitignore
├── requirements.txt
└── README.md
```

## Dashboard

### Página 1 — Visão Geral Financeira

Apresenta receita, lucro, margem e unidades vendidas, além da evolução mensal, receita por país e lucro por segmento.

![Visão Geral Financeira](docs/dashboard_visao_geral.png)

### Página 2 — Análise Comercial

Compara receita e lucro por produto, margem por segmento e receita na matriz país × produto.

![Análise Comercial](docs/dashboard_comercial.png)

### Página 3 — Rentabilidade e Descontos

Analisa lucro e margem por faixa de desconto, a relação entre descontos e lucro por produto e a rentabilidade por segmento.

![Rentabilidade e Descontos](docs/dashboard_rentabilidade.png)

## Análises validadas

### Observações dos dados

- `Paseo` lidera receita (33.011.143,95) e lucro (4.797.437,95) entre os produtos.
- `Government` concentra a maior receita por segmento (52.504.260,67) e o maior lucro (11.388.173,17).
- `Enterprise` apresenta lucro total negativo (-614.545,62), apesar de receita de 19.611.694,38.
- A faixa `Low` gera o maior lucro agregado entre as faixas de desconto (6.188.857,70).
- Registros sem desconto, classificados como `None`, têm margem agregada de aproximadamente 21,86%.

### Possíveis interpretações

Os resultados sugerem investigar a composição de custos e descontos do segmento `Enterprise` e preservar os fatores que sustentam a rentabilidade de `Government` e `Paseo`. A associação entre descontos menores e margens maiores merece análise controlada por produto, país e segmento; os agregados, isoladamente, não demonstram causalidade.

## Como executar

### Pré-requisitos

- Python compatível com as versões listadas em `requirements.txt`;
- PostgreSQL com os utilitários `createdb` e `psql` disponíveis no `PATH`;
- Power BI Desktop para abrir e atualizar o relatório.

Os exemplos abaixo usam PowerShell no Windows.

### 1. Clonar e entrar no projeto

```powershell
git clone <URL_DO_REPOSITORIO>
Set-Location financial-analytics
```

Substitua `<URL_DO_REPOSITORIO>` pela URL criada no GitHub.

### 2. Criar o ambiente e instalar as dependências

```powershell
py -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
```

### 3. Criar o banco e os schemas de entrada

```powershell
createdb -h localhost -p 5432 -U postgres financial_analytics
psql -h localhost -p 5432 -U postgres -d financial_analytics -f sql/00_create_schemas.sql
```

O usuário informado deve ter permissão para criar schemas e tabelas.

### 4. Configurar as variáveis de ambiente

```powershell
Copy-Item .env.example .env
```

Edite apenas o `.env` local:

```env
DB_HOST=localhost
DB_PORT=5432
DB_NAME=financial_analytics
DB_USER=postgres
DB_PASSWORD=sua_senha_local
```

O `.env` contém credenciais e não deve ser enviado ao Git.

### 5. Testar a conexão e executar o ETL

```powershell
python etl/test_connection.py
python etl/load.py
python etl/transform.py
```

`load.py` já chama `extract.py`. Para inspecionar somente a extração, use `python etl/extract.py`.

### 6. Criar, popular e validar o Data Warehouse

```powershell
psql -h localhost -p 5432 -U postgres -d financial_analytics -f sql/01_create_dw.sql
psql -h localhost -p 5432 -U postgres -d financial_analytics -f sql/02_populate_dw.sql
psql -h localhost -p 5432 -U postgres -d financial_analytics -f sql/03_validate_dw.sql
psql -h localhost -p 5432 -U postgres -d financial_analytics -f sql/04_analytics.sql
```

O script de população recarrega `dw.fato_vendas`; execute-o no banco destinado a este projeto.

### 7. Abrir o dashboard

Abra `powerbi/financial_dashboard.pbix` no Power BI Desktop, confira a fonte PostgreSQL e atualize as credenciais locais. Em seguida, use **Atualizar** para consultar o Data Warehouse.

## Segurança antes da publicação

- Confirme que `.env` não aparece em `git status` como arquivo novo ou modificado a ser publicado.
- Se um `.env` já tiver sido rastreado, remova-o apenas do índice com `git rm --cached .env`, faça a rotação da senha e então crie um commit de segurança.
- `git rm --cached` não remove cópias históricas: se a credencial já foi registrada em um commit, a rotação antes da publicação é obrigatória. A reescrita do histórico deve ser uma decisão explícita.
- Não publique senhas, exports de credenciais nem arquivos temporários do Power BI.
- O `.pbix` definitivo é parte do portfólio e não é ignorado.

## Melhorias futuras

- orquestração e agendamento do pipeline ETL;
- testes automatizados de qualidade e regressão de métricas;
- cargas incrementais e controle de histórico;
- logs estruturados, observabilidade e alertas;
- atualização automatizada do conjunto semântico do Power BI;
- containerização do PostgreSQL e do ETL com Docker.

Esses itens são possibilidades de evolução e não fazem parte da implementação atual.

## Fonte dos dados

O arquivo utilizado é o **Financial Sample Excel workbook**, disponibilizado pela Microsoft para exemplos do Power BI. A página oficial de descrição e download está no [Microsoft Learn](https://learn.microsoft.com/en-us/power-bi/create-reports/sample-financial-download).

