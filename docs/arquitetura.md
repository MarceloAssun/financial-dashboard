# Arquitetura técnica — Financial Analytics

## Visão geral

O Financial Analytics transforma o arquivo `data/raw/Financial Sample.xlsx`, da amostra financeira oficial da Microsoft, em um Data Warehouse PostgreSQL consumido por um dashboard Power BI. O pipeline mantém os dados de origem na camada `raw`, aplica regras de qualidade com Python e Pandas na camada `staging` e organiza os dados analíticos em um modelo estrela no schema `dw`.

```mermaid
flowchart LR
    A[Excel<br/>Financial Sample.xlsx]
    B[Python<br/>extract.py e load.py]
    C[(PostgreSQL<br/>schema raw)]
    D[Pandas<br/>transform.py]
    E[(PostgreSQL<br/>schema staging)]
    F[(Data Warehouse<br/>schema dw)]
    G[Power BI<br/>3 páginas]

    A --> B --> C --> D --> E --> F --> G
```

## Origem dos dados

- Arquivo local: `data/raw/Financial Sample.xlsx`.
- Fonte: [Financial Sample Excel workbook for Power BI — Microsoft Learn](https://learn.microsoft.com/en-us/power-bi/create-reports/sample-financial-download).
- Granularidade: uma linha por registro financeiro da amostra.
- Volume validado: 700 registros, entre setembro de 2013 e dezembro de 2014.
- Domínios: 6 produtos, 5 países, 5 segmentos e 4 classificações finais de desconto, incluindo `None`.

O arquivo original é lido, mas não é modificado pelo pipeline.

## Processo ETL

### 1. Extração

`etl/extract.py` resolve o caminho do Excel a partir da raiz do projeto e usa `pandas.read_excel`. O script exibe quantidade de linhas e colunas, amostra, tipos inferidos e contagem de nulos. Ele também pode ser executado isoladamente para inspecionar a fonte.

### 2. Carga em RAW

`etl/load.py`:

1. carrega as variáveis de conexão do `.env`;
2. chama `extrair_dados()`;
3. remove espaços externos dos nomes de colunas, converte-os para minúsculas e substitui espaços por `_`;
4. grava o DataFrame como `raw.financial_sales` com `if_exists="replace"`;
5. consulta a quantidade carregada.

Por usar `replace`, a tabela RAW é uma fotografia completa da execução, não uma carga incremental.

### 3. Transformação e carga em STAGING

`etl/transform.py` lê `raw.financial_sales` e aplica:

- nova padronização defensiva dos nomes de colunas;
- validação de registros sem faixa de desconto;
- preenchimento de faixa ausente com `None`, desde que o desconto monetário seja zero;
- contagem de nulos e remoção apenas de duplicatas exatas;
- conversão da data com coerção de valores inválidos;
- conversão dos campos financeiros e de unidades para tipos numéricos;
- rejeição de nulos nas colunas obrigatórias;
- validação das identidades `gross_sales - discounts = sales` e `sales - cogs = profit`, com tolerância de 0,05;
- remoção de espaços externos nas categorias;
- derivação de `year` e `month_number` a partir de `date`.

O resultado é gravado em `staging.financial_sales`, também com substituição completa da tabela.

### 4. Construção do Data Warehouse

- `sql/01_create_dw.sql` cria o schema `dw`, quatro dimensões e a tabela fato.
- `sql/02_populate_dw.sql` carrega as dimensões, valida todos os relacionamentos, recarrega `dw.fato_vendas` dentro de uma transação e compara as contagens de origem e destino.
- `sql/03_validate_dw.sql` compara volumes e totais financeiros entre STAGING e DW.
- `sql/04_analytics.sql` contém consultas somente leitura usadas como referência para indicadores e análises.

## Papel dos schemas

| Schema | Papel | Objeto principal |
|---|---|---|
| `raw` | Preservar a estrutura recebida, com padronização apenas técnica dos nomes das colunas. | `raw.financial_sales` |
| `staging` | Armazenar dados tipados, limpos e validados antes da modelagem. | `staging.financial_sales` |
| `dw` | Disponibilizar o modelo dimensional otimizado para análise e Power BI. | dimensões e `dw.fato_vendas` |

## Modelo dimensional

```mermaid
erDiagram
    DIM_PRODUTO ||--o{ FATO_VENDAS : classifica
    DIM_PAIS ||--o{ FATO_VENDAS : localiza
    DIM_SEGMENTO ||--o{ FATO_VENDAS : segmenta
    DIM_TEMPO ||--o{ FATO_VENDAS : data

    DIM_PRODUTO {
        int id_produto PK
        varchar produto UK
    }
    DIM_PAIS {
        int id_pais PK
        varchar pais UK
    }
    DIM_SEGMENTO {
        int id_segmento PK
        varchar segmento UK
    }
    DIM_TEMPO {
        int id_tempo PK
        date data UK
        int dia
        int mes
        int trimestre
        int ano
    }
    FATO_VENDAS {
        bigint id_venda PK
        int id_produto FK
        int id_pais FK
        int id_segmento FK
        int id_tempo FK
        varchar faixa_desconto
        numeric unidades_vendidas
        numeric preco_fabricacao
        numeric preco_venda
        numeric vendas_brutas
        numeric descontos
        numeric receita
        numeric custo
        numeric lucro
    }
```

Cada dimensão se relaciona com a fato em uma relação de um para muitos. `faixa_desconto` permanece como atributo degenerado diretamente na fato, conforme a modelagem implementada. Os valores monetários usam `NUMERIC(18,2)` no PostgreSQL.

## Qualidade e reconciliação

As validações implementadas cobrem:

- presença dos campos obrigatórios;
- datas e números convertíveis;
- duplicatas exatas;
- consistência da faixa de desconto ausente;
- reconciliação de vendas e lucro no nível do registro;
- correspondência completa entre STAGING e dimensões;
- igualdade da quantidade de registros entre STAGING e fato;
- comparação dos totais de receita, custo e lucro entre as camadas.

Os valores de referência, calculados a partir dos dados e não inseridos nos scripts, são:

| Indicador | Valor validado |
|---|---:|
| Registros | 700 |
| Receita total | 118.726.350,26 |
| Lucro total | 16.893.702,26 |
| Margem de lucro | 14,23% |
| Unidades vendidas | 1.125.806,00 |

## Integração com Power BI

O arquivo `powerbi/financial_dashboard.pbix` contém o relatório. No Power BI Desktop, a fonte PostgreSQL deve apontar para o banco configurado no `.env`, e o modelo deve consumir as tabelas do schema `dw`. Credenciais e nível de privacidade são configurações locais e não ficam documentados no repositório.

Os indicadores apresentados no relatório derivam de:

- receita total: soma de `dw.fato_vendas.receita`;
- lucro total: soma de `dw.fato_vendas.lucro`;
- margem de lucro: lucro total dividido pela receita total;
- unidades vendidas: soma de `dw.fato_vendas.unidades_vendidas`;
- análises por tempo, país, segmento e produto: agregações da fato pelas dimensões;
- análises de desconto: agregações pelo atributo `faixa_desconto`.

As medidas DAX permanecem dentro do arquivo `.pbix`; este repositório não contém uma exportação textual dessas medidas.

## Ordem de execução

1. Criar o banco PostgreSQL.
2. Executar `sql/00_create_schemas.sql`.
3. Configurar `.env` e, opcionalmente, executar `etl/test_connection.py`.
4. Executar `etl/load.py`, que chama a extração e carrega RAW.
5. Executar `etl/transform.py`, que produz STAGING.
6. Executar `sql/01_create_dw.sql`.
7. Executar `sql/02_populate_dw.sql`.
8. Executar `sql/03_validate_dw.sql`.
9. Consultar `sql/04_analytics.sql` e atualizar o Power BI.

