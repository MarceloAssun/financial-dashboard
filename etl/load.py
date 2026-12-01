import os
from pathlib import Path

from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

from extract import extrair_dados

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

def carregar_dados():
    df = extrair_dados()
    
    #Padronizar tecnica dos nomes das colunas
    df.columns = (
        df.columns
        .str.strip()
        .str.lower()
        .str.replace(" ", "_", regex=False)
    )

    print("\nCarregando dados para o banco de dados...")

    with engine.connect() as connection:
        df.to_sql(
            "financial_sales",
            con=connection,
            schema="raw",
            if_exists="replace",
            index=False
        )

    print("\nCarregamento concluído!")

    with engine.connect() as connection:    
        total = connection.execute(
            text("SELECT COUNT(*) FROM raw.financial_sales")
        ).scalar()

        print(f"\nTotal de registros carregados: {total}")

if __name__ == "__main__":
    carregar_dados()