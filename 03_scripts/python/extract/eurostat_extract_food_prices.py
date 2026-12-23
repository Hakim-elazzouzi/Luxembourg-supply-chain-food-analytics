"""
eurostat_extract_food_prices.py

Purpose: Download monthly food price indices from Eurostat (prc_fpmt_m).
Output:  01_datasets/source_eurostat/eurostat_food_price.csv
Usage:   run from the repository root
         python 03_scripts/python/extract/eurostat_extract_food_prices.py
"""

from datetime import date
from pathlib import Path
import requests
import pandas as pd

#Part A: the settings

BASE_URL = (
"https://ec.europa.eu/eurostat/api/dissemination/sdmx/3.0"
"/data/dataflow/ESTAT/prc_fpmt_m/1.0/*.*.*.*.*"
)

COICOP_CODES = [
"CP011", "CP01111", "CP011131", "CP011139", "CP01115", "CP01122", "CP0113",
"CP0114", "CP0115", "CP0116", "CP0117", "CP0122", "CP0123",
]

INDEX_TYPES = ["ACPI", "HICP", "PPI", "IPI"]
COUNTRIES = ["EU27_2020", "BE", "DE", "FR", "LU"]
UNIT = "I25"

START = "2005-01"
END = date.today().strftime("%Y-%m")

OUTPUT_FILE = Path("01_datasets/source_eurostat/eurostat_food_price.csv")

#Part B: build the URL and call the API

url = (
    f"{BASE_URL}"
    f"?c[freq]=M"
    f"&c[coicop18]={','.join(COICOP_CODES)}"
    f"&c[indx]={','.join(INDEX_TYPES)}"
    f"&c[unit]={UNIT}"
    f"&c[geo]={','.join(COUNTRIES)}"
    f"&c[TIME_PERIOD]=ge:{START}+le:{END}"
    "&compress=false&format=csvdata&formatVersion=1.0&lang=en&labels=label_only"
)

print("Calling the Eurostat API...")
response = requests.get(url, timeout=300)
response.raise_for_status()

#Part C: save the raw data to a file

OUTPUT_FILE.parent.mkdir(parents=True, exist_ok=True)
OUTPUT_FILE.write_bytes(response.content)
print("Saved:", OUTPUT_FILE)

#Part E: a quick check (read the file back)

df = pd.read_csv(OUTPUT_FILE, encoding="utf-8")

print("Rows:", len(df))
print("Columns:", df.columns.tolist())

for column in ["coicop18", "indx", "unit", "geo"]:
    print(column, "->", df[column].nunique(), "different values")
    
print("First period:", df["TIME_PERIOD"].min())
print("Last period:", df["TIME_PERIOD"].max())

