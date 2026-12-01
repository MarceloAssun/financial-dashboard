import os
from pathlib import Path

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

# 1. Configuração do banco de dados
BASE_DIR = Path(__file__).resolve().parent.parent
load_dotenv(BASE_DIR / ".env")

url = URL.create(
    "postgresql+psycopg",
    username=os.getenv("DB_USER"),
    password=os.getenv("DB_PASSWORD"),
    host=os.getenv("DB_HOST"),
    port=int(os.getenv("DB_PORT", "5432")),
    database=os.getenv("DB_NAME")
)

engine = create_engine(url)

def transformar_dados():
    print("Iniciando transformação dos dados...")

    # 2. Extração dos dados
    with engine.connect() as connection:
        df = pd.read_sql(text("SELECT * FROM raw.financial_sales"), connection)
    
    # 3. Padronização dos nomes das colunas
    df.columns = (
        df.columns
        .str.strip()
        .str.lower()
        .str.replace(" ", "_", regex=False)
    )
    
    # Tratamento dos registros sem desconto
    sem_faixa = df["discount_band"].isna()

    if (df.loc[sem_faixa, "discounts"] != 0).any():
        raise ValueError(
            "Existem registros sem faixa de desconto "
            "que possuem desconto diferente de zero."
        )

    df["discount_band"] = df["discount_band"].fillna("None")

    print("Registros sem desconto classificados como None.")

     # 4. Verificação de valores nulos
    print("\nValores nulos por coluna:")    
    print(df.isnull().sum())
    
    # 5. Verificação de duplicidades
    print("\nVerificando duplicidades...")
    duplicados = df.duplicated().sum()
    print(f"\nRegistros duplicados: {duplicados}")
    # Remover somente duplicatas exatas
    df = df.drop_duplicates()
    
    # 6. Padronização das datas
    df["date"] = pd.to_datetime(df["date"], errors="coerce")
    
    # 7. Conversão dos campos numéricos
    colunas_numericas = [
        "units_sold",
        "manufacturing_price",
        "sale_price",
        "gross_sales",
        "discounts",
        "sales",
        "cogs",
        "profit"
    ]
    
    for coluna in colunas_numericas:
        df[coluna] = pd.to_numeric(df[coluna], errors="coerce")
        
    # 8. Verificação de valores inválidos
    colunas_obrigatorias = [
        "segment",
        "country",
        "product",
        "date",
        "units_sold",
        "sales",
        "cogs",
        "profit"
    ]
    
    invalidos = df[colunas_obrigatorias].isnull().any(axis=1)
    
    if invalidos.any():
        print(f"\nRegistro com valores invalidos: {invalidos.sum()}")
        raise ValueError("Existem registros com valores obrigatorios ausentes ou inválidos. Verifique os logs para mais detalhes.")
    
     # 9. Verificação de consistência financeira
    tolrance = 0.05
    
    erro_vendas = (
        df["gross_sales"] - df["discounts"] - df["sales"]).abs() > tolrance
    
    erro_lucro = (
        df["sales"] - df["cogs"] - df["profit"]).abs() > tolrance
    
    print(f"Inconsistências financeiras (vendas): {erro_vendas.sum()}") 
    print(f"Inconsistências financeiras (lucro): {erro_lucro.sum()}") 
    
    if erro_vendas.any() or erro_lucro.any():
        raise ValueError("Existem inconsistências financeiras nos registros. Verifique os logs para mais detalhes.")
    
     # 10. Padronização das categorias
    colunas_texto = [
        "segment",
        "country",
        "product",
        "discount_band"
    ]
    
    for coluna in colunas_texto:
        df[coluna] = df[coluna].astype("string").str.strip()
        
    # 11. Padronização dos campos temporais 
    df["year"] = df["date"].dt.year
    df["month_number"] = df["date"].dt.month

    # 12. Carregamento na camada STAGING
    with engine.begin() as conexao:
        df.to_sql(
            name="financial_sales",
            con=conexao,
            schema="staging",
            if_exists="replace",
            index=False,
            chunksize=100
        )
    
    print("\nTransformação concluída!")
    print(f"Registros tratados: {len(df)}")

    return df


if __name__ == "__main__":
    transformar_dados()
    