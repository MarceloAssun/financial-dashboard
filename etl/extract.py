#Caminho do projeto
from pathlib import Path
import pandas as pd

BASE_DIR = Path(__file__).resolve().parent.parent

#Caminho do excel
ARQUIVO = BASE_DIR / "data" / "raw" / "Financial Sample.xlsx"

def extrair_dados():
    print("Iniciando extração dos dados...")

    df = pd.read_excel(ARQUIVO)

    print("\n'Extração concluída!")
    print(f"Total de registros extraídos: {len(df)}")
    print(f"Colunas extraídas: {len(df.columns)}")

    print("\nPrimeiros 5 registros extraídos:")
    print(df.head().to_string(index=False))

    print("\nTipos de dados:")
    print(df.dtypes)

    print("\nValores nulos por coluna:")
    print(df.isnull().sum())

    return df


if __name__ == "__main__":
    extrair_dados()