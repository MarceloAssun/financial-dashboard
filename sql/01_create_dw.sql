
CREATE SCHEMA IF NOT EXISTS dw;

-- ==========================================
-- DIMENSÃO PRODUTO
-- ==========================================

CREATE TABLE IF NOT EXISTS dw.dim_produto (
    id_produto INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    produto VARCHAR(100) NOT NULL UNIQUE
);

-- ==========================================
-- DIMENSÃO PAÍS
-- ==========================================

CREATE TABLE IF NOT EXISTS dw.dim_pais (
    id_pais INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    pais VARCHAR(100) NOT NULL UNIQUE
);

-- ==========================================
-- DIMENSÃO SEGMENTO
-- ==========================================

CREATE TABLE IF NOT EXISTS dw.dim_segmento (
    id_segmento INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    segmento VARCHAR(100) NOT NULL UNIQUE
);

-- ==========================================
-- DIMENSÃO TEMPO
-- ==========================================

CREATE TABLE IF NOT EXISTS dw.dim_tempo (
    id_tempo INTEGER PRIMARY KEY,
    data DATE NOT NULL UNIQUE,
    dia INTEGER NOT NULL,
    mes INTEGER NOT NULL,
    trimestre INTEGER NOT NULL,
    ano INTEGER NOT NULL
);

-- ==========================================
-- TABELA FATO VENDAS
-- ==========================================

CREATE TABLE IF NOT EXISTS dw.fato_vendas (
    id_venda BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    id_produto INTEGER NOT NULL,
    id_pais INTEGER NOT NULL,
    id_segmento INTEGER NOT NULL,
    id_tempo INTEGER NOT NULL,

    faixa_desconto VARCHAR(50) NOT NULL,

    unidades_vendidas NUMERIC(18,2),
    preco_fabricacao NUMERIC(18,2),
    preco_venda NUMERIC(18,2),
    vendas_brutas NUMERIC(18,2),
    descontos NUMERIC(18,2),
    receita NUMERIC(18,2),
    custo NUMERIC(18,2),
    lucro NUMERIC(18,2),

    CONSTRAINT fk_produto
        FOREIGN KEY (id_produto)
        REFERENCES dw.dim_produto(id_produto),

    CONSTRAINT fk_pais
        FOREIGN KEY (id_pais)
        REFERENCES dw.dim_pais(id_pais),

    CONSTRAINT fk_segmento
        FOREIGN KEY (id_segmento)
        REFERENCES dw.dim_segmento(id_segmento),

    CONSTRAINT fk_tempo
        FOREIGN KEY (id_tempo)
        REFERENCES dw.dim_tempo(id_tempo)
);
