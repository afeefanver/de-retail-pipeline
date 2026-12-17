
import csv

with open(
    r"D:\Storilabs\de-retail-pipeline\data\raw_orders - raw_orders.csv",
    newline="",
    encoding="utf-8"
) as f:
    reader = csv.reader(f)
    rows = list(reader)

print("Total rows:", len(rows))
print("First 5 rows:")
for row in rows[:5]:
    print(row)
