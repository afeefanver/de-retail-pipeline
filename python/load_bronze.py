import csv
import psycopg2
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CSV_PATH = ROOT / "data" / "raw_orders - raw_orders.csv"
SQL_PATH = ROOT / "sql" / "01_bronze_load.sql"

conn = psycopg2.connect(
    dbname="retail_dw", user="postgres", password="a77e0c160c74",
    host="localhost", port=5432,
)

with conn, conn.cursor() as cur:
    # 1. (re)create the empty bronze table
    cur.execute(SQL_PATH.read_text())

    # 2. read header so the column list always matches the file
    with open(CSV_PATH, newline="", encoding="utf-8") as f:
        header = next(csv.reader(f))
    cols = ", ".join(header)

    # 3. load the CSV untouched
    with open(CSV_PATH, encoding="utf-8") as f:
        cur.copy_expert(
            f"COPY bronze.raw_orders ({cols}) FROM STDIN WITH (FORMAT csv, HEADER true)",
            f,
        )

    cur.execute("SELECT COUNT(*) FROM bronze.raw_orders;")
    print("Rows in bronze.raw_orders:", cur.fetchone()[0])

conn.close()