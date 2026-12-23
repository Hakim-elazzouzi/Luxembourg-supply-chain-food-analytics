"""
eurostat_extract_food_trade.py

Purpose: Download monthly food imports and exports from Eurostat Comext (ds-045409).
Output:  01_datasets/source_eurostat/eurostat_comext_trade.csv
Usage:   run from the repository root
         python 03_scripts/python/extract/eurostat_extract_food_trade.py
"""

from datetime import date
from pathlib import Path
import requests
import pandas as pd

# Part A: the settings

BASE_URL = (
    "https://ec.europa.eu/eurostat/api/comext/dissemination/sdmx/3.0"
    "/data/dataflow/ESTAT/ds-045409/1.0/*.*.*.*.*.*"
)

REPORTERS = ["BE", "DE", "FR", "LU"]
PARTNERS = ["BE", "DE", "FR", "LU", "WORLD"]
PRODUCTS = ["02", "03", "04", "07", "08", "09", "10", "11", "15", "19"]
FLOWS = ["1", "2"]
INDICATORS = ["VALUE_IN_EUROS", "QUANTITY_IN_100KG"]

START = "2005-01"
END = date.today().strftime("%Y-%m")

OUTPUT_FILE = Path("01_datasets/source_eurostat/eurostat_comext_trade.csv")

# Part B: build the URL and call the API

url = (
    f"{BASE_URL}"
    f"?c[freq]=M"
    f"&c[reporter]={','.join(REPORTERS)}"
    f"&c[partner]={','.join(PARTNERS)}"
    f"&c[product]={','.join(PRODUCTS)}"
    f"&c[flow]={','.join(FLOWS)}"
    f"&c[indicators]={','.join(INDICATORS)}"
    f"&c[TIME_PERIOD]=ge:{START}+le:{END}"
    "&compress=false&format=csvdata&formatVersion=1.0&lang=en&labels=label_only"
)

print("Calling the Comext API...")
response = requests.get(url, timeout=600)
response.raise_for_status()

# Part C: save the raw data to a file

OUTPUT_FILE.parent.mkdir(parents=True, exist_ok=True)
OUTPUT_FILE.write_bytes(response.content)
print("Saved:", OUTPUT_FILE)

# Part D: a quick check (read the file back)

df = pd.read_csv(OUTPUT_FILE, encoding="utf-8")

print("Rows:", len(df))
print("Columns:", df.columns.tolist())

for column in ["reporter", "partner", "product", "flow", "indicators"]:
    print(column, "->", df[column].nunique(), "different values")

print("First period:", df["TIME_PERIOD"].min())
print("Last period:", df["TIME_PERIOD"].max())
