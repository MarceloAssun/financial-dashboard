
BEGIN;

-- ==========================================
-- 1. POPULAR DIMENSÃO PRODUTO
-- ==========================================

INSERT INTO dw.dim_produto (produto)
SELECT DISTINCT product
FROM staging.financial_sales
WHERE product IS NOT NULL
ON CONFLICT (produto) DO NOTHING;

-- ==========================================
-- 2. POPULAR DIMENSÃO PAÍS
-- ==========================================

INSERT INTO dw.dim_pais (pais)
SELECT DISTINCT country
FROM staging.financial_sales
WHERE country IS NOT NULL
ON CONFLICT (pais) DO NOTHING;

-- ==========================================
-- 3. POPULAR DIMENSÃO SEGMENTO
-- ==========================================

INSERT INTO dw.dim_segmento (segmento)
SELECT DISTINCT segment
FROM staging.financial_sales
WHERE segment IS NOT NULL
ON CONFLICT (segmento) DO NOTHING;

-- ==========================================
-- 4. POPULAR DIMENSÃO TEMPO
-- ==========================================

INSERT INTO dw.dim_tempo (
    id_tempo,
    data,
    dia,
    mes,
    trimestre,
    ano
)
SELECT DISTINCT
    TO_CHAR(date, 'YYYYMMDD')::INTEGER,
    date::DATE,
    EXTRACT(DAY FROM date)::INTEGER,
    EXTRACT(MONTH FROM date)::INTEGER,
    EXTRACT(QUARTER FROM date)::INTEGER,
    EXTRACT(YEAR FROM date)::INTEGER
FROM staging.financial_sales
WHERE date IS NOT NULL
ON CONFLICT (id_tempo) DO NOTHING;

-- ==========================================
-- 5. VALIDAR RELACIONAMENTOS
-- ==========================================

DO $$
DECLARE
    total_origem BIGINT;
    total_relacionado BIGINT;
BEGIN
    SELECT COUNT(*) INTO total_origem
    FROM staging.financial_sales;

    SELECT COUNT(*) INTO total_relacionado
    FROM staging.financial_sales f
    JOIN dw.dim_produto p
        ON f.product = p.produto
    JOIN dw.dim_pais pa
        ON f.country = pa.pais
    JOIN dw.dim_segmento s
        ON f.segment = s.segmento
    JOIN dw.dim_tempo t
        ON f.date::DATE = t.data;

    IF total_origem <> total_relacionado THEN
        RAISE EXCEPTION
            'Falha nos relacionamentos: origem %, relacionados %',
            total_origem, total_relacionado;
    END IF;
END $$;

-- ==========================================
-- 6. RECARREGAR A TABELA FATO
-- ==========================================

TRUNCATE TABLE dw.fato_vendas
RESTART IDENTITY;

INSERT INTO dw.fato_vendas (
    id_produto,
    id_pais,
    id_segmento,
    id_tempo,
    faixa_desconto,
    unidades_vendidas,
    preco_fabricacao,
    preco_venda,
    vendas_brutas,
    descontos,
    receita,
    custo,
    lucro
)
SELECT
    p.id_produto,
    pa.id_pais,
    s.id_segmento,
    t.id_tempo,

    COALESCE(f.discount_band, 'None'),

    f.units_sold,
    f.manufacturing_price,
    f.sale_price,
    f.gross_sales,
    f.discounts,
    f.sales,
    f.cogs,
    f.profit

FROM staging.financial_sales f

INNER JOIN dw.dim_produto p
    ON f.product = p.produto

INNER JOIN dw.dim_pais pa
    ON f.country = pa.pais

INNER JOIN dw.dim_segmento s
    ON f.segment = s.segmento

INNER JOIN dw.dim_tempo t
    ON f.date::DATE = t.data;

-- ==========================================
-- 7. VALIDAR QUANTIDADE CARREGADA
-- ==========================================

DO $$
DECLARE
    total_origem BIGINT;
    total_destino BIGINT;
BEGIN
    SELECT COUNT(*) INTO total_origem
    FROM staging.financial_sales;

    SELECT COUNT(*) INTO total_destino
    FROM dw.fato_vendas;

    IF total_origem <> total_destino THEN
        RAISE EXCEPTION
            'Carga incompleta: origem %, destino %',
            total_origem, total_destino;
    END IF;
END $$;

COMMIT;
