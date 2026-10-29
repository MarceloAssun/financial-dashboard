import os 
from pathlib import Path
from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

# Carrega as variáveis de ambiente
BASE_DIR = Path(__file__).resolve().parent.parent
load_dotenv(BASE_DIR / ".env")

# Configura a conexão
url = URL.create(
    drivername="postgresql+psycopg",
    username=os.getenv("DB_USER"),
    password=os.getenv("DB_PASSWORD"),
    host=os.getenv("DB_HOST"),
    port=int(os.getenv("DB_PORT", "5432")),
    database=os.getenv("DB_NAME")
)

engine = create_engine(url)

# Testa a conexão
try:
    with engine.connect() as connection:
        result = connection.execute(text("SELECT current_database()"))

        print("Conexão realizada com sucesso!")
        print("Banco: ", result.scalar())

except Exception as erro:
    print("Erro ao conectar ao banco de dados:")
    print(erro)