
-- ==========================================
-- 1. QUANTIDADE DE REGISTROS
-- ==========================================

SELECT 'dim_produto' AS tabela, COUNT(*) AS registros
FROM dw.dim_produto

UNION ALL

SELECT 'dim_pais', COUNT(*)
FROM dw.dim_pais

UNION ALL

SELECT 'dim_segmento', COUNT(*)
FROM dw.dim_segmento

UNION ALL

SELECT 'dim_tempo', COUNT(*)
FROM dw.dim_tempo

UNION ALL

SELECT 'fato_vendas', COUNT(*)
FROM dw.fato_vendas;


-- ==========================================
-- 2. COMPARAR TOTAIS FINANCEIROS
-- ==========================================

SELECT
    'STAGING' AS origem,
    ROUND(SUM(sales)::NUMERIC, 2) AS receita,
    ROUND(SUM(cogs)::NUMERIC, 2) AS custo,
    ROUND(SUM(profit)::NUMERIC, 2) AS lucro
FROM staging.financial_sales

UNION ALL

SELECT
    'DATA WAREHOUSE',
    ROUND(SUM(receita), 2),
    ROUND(SUM(custo), 2),
    ROUND(SUM(lucro), 2)
FROM dw.fato_vendas;


-- ==========================================
-- 3. VENDAS POR PAÍS
-- ==========================================

SELECT
    p.pais,
    ROUND(SUM(f.receita), 2) AS receita_total,
    ROUND(SUM(f.lucro), 2) AS lucro_total
FROM dw.fato_vendas f
INNER JOIN dw.dim_pais p
    ON f.id_pais = p.id_pais
GROUP BY p.pais
ORDER BY receita_total DESC;


-- ==========================================
-- 4. ANÁLISE POR FAIXA DE DESCONTO
-- ==========================================

SELECT
    faixa_desconto,
    COUNT(*) AS registros,
    ROUND(SUM(descontos), 2) AS total_descontos,
    ROUND(SUM(receita), 2) AS receita_total,
    ROUND(SUM(lucro), 2) AS lucro_total
FROM dw.fato_vendas
GROUP BY faixa_desconto
ORDER BY receita_total DESC;
