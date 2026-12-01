-- Consultas analiticas de referencia para o Data Warehouse.
-- Este arquivo e somente leitura e pode ser executado apos 02_populate_dw.sql.

-- 1. Indicadores gerais
SELECT
    ROUND(SUM(receita), 2) AS receita_total,
    ROUND(SUM(lucro), 2) AS lucro_total,
    ROUND(
        (100 * SUM(lucro) / NULLIF(SUM(receita), 0))::NUMERIC,
        2
    ) AS margem_lucro_percentual,
    ROUND(SUM(unidades_vendidas), 2) AS unidades_vendidas
FROM dw.fato_vendas;

-- 2. Evolucao mensal da receita e do lucro
SELECT
    t.ano,
    t.mes,
    ROUND(SUM(f.receita), 2) AS receita_total,
    ROUND(SUM(f.lucro), 2) AS lucro_total
FROM dw.fato_vendas AS f
INNER JOIN dw.dim_tempo AS t
    ON t.id_tempo = f.id_tempo
GROUP BY t.ano, t.mes
ORDER BY t.ano, t.mes;

-- 3. Desempenho por pais
SELECT
    p.pais,
    ROUND(SUM(f.receita), 2) AS receita_total,
    ROUND(SUM(f.lucro), 2) AS lucro_total,
    ROUND(
        (100 * SUM(f.lucro) / NULLIF(SUM(f.receita), 0))::NUMERIC,
        2
    ) AS margem_lucro_percentual
FROM dw.fato_vendas AS f
INNER JOIN dw.dim_pais AS p
    ON p.id_pais = f.id_pais
GROUP BY p.pais
ORDER BY receita_total DESC;

-- 4. Desempenho por segmento
SELECT
    s.segmento,
    ROUND(SUM(f.receita), 2) AS receita_total,
    ROUND(SUM(f.lucro), 2) AS lucro_total,
    ROUND(
        (100 * SUM(f.lucro) / NULLIF(SUM(f.receita), 0))::NUMERIC,
        2
    ) AS margem_lucro_percentual
FROM dw.fato_vendas AS f
INNER JOIN dw.dim_segmento AS s
    ON s.id_segmento = f.id_segmento
GROUP BY s.segmento
ORDER BY receita_total DESC;

-- 5. Desempenho por produto
SELECT
    p.produto,
    ROUND(SUM(f.receita), 2) AS receita_total,
    ROUND(SUM(f.lucro), 2) AS lucro_total,
    ROUND(
        (100 * SUM(f.lucro) / NULLIF(SUM(f.receita), 0))::NUMERIC,
        2
    ) AS margem_lucro_percentual
FROM dw.fato_vendas AS f
INNER JOIN dw.dim_produto AS p
    ON p.id_produto = f.id_produto
GROUP BY p.produto
ORDER BY receita_total DESC;

-- 6. Impacto das faixas de desconto
SELECT
    faixa_desconto,
    COUNT(*) AS registros,
    ROUND(SUM(descontos), 2) AS descontos_total,
    ROUND(SUM(receita), 2) AS receita_total,
    ROUND(SUM(lucro), 2) AS lucro_total,
    ROUND(
        (100 * SUM(lucro) / NULLIF(SUM(receita), 0))::NUMERIC,
        2
    ) AS margem_lucro_percentual
FROM dw.fato_vendas
GROUP BY faixa_desconto
ORDER BY receita_total DESC;

-- 7. Matriz de rentabilidade por segmento e faixa de desconto
SELECT
    s.segmento,
    f.faixa_desconto,
    ROUND(SUM(f.receita), 2) AS receita_total,
    ROUND(SUM(f.lucro), 2) AS lucro_total,
    ROUND(
        (100 * SUM(f.lucro) / NULLIF(SUM(f.receita), 0))::NUMERIC,
        2
    ) AS margem_lucro_percentual
FROM dw.fato_vendas AS f
INNER JOIN dw.dim_segmento AS s
    ON s.id_segmento = f.id_segmento
GROUP BY s.segmento, f.faixa_desconto
ORDER BY s.segmento, f.faixa_desconto;

