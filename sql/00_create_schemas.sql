-- Execute este script no banco financial_analytics antes do pipeline ETL.
-- As instrucoes sao idempotentes e nao removem objetos existentes.

BEGIN;

CREATE SCHEMA IF NOT EXISTS raw;
CREATE SCHEMA IF NOT EXISTS staging;

COMMIT;

