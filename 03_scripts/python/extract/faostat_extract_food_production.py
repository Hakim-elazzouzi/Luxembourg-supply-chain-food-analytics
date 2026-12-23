"""
faostat_extract_food_production.py

Purpose: Download yearly food production from FAOSTAT (QCL).
Output:  01_datasets/source_faostat/faostat_production.csv
Login:   FAOSTAT_USER and FAOSTAT_PASSWORD in the .env file
Usage:   run from the repository root
         python 03_scripts/python/extract/faostat_extract_food_production.py
"""

import os
from pathlib import Path

import pandas as pd
import requests
from dotenv import load_dotenv
from datetime import date


load_dotenv()  # reads your login from the .env file

# Settings
BASE = "https://faostatservices.fao.org/api/v1"
LOGIN_URL = f"{BASE}/auth/login"
DATA_URL = f"{BASE}/en/data/QCL"

AREAS = ["255", "68", "79", "256"]   # Belgium, France, Germany, Luxembourg
ITEMS = ["1062", "882", "1717", "1738", "1765", "1732", "1735"]
ELEMENT = "2510"                     # Production
START_YEAR = 2005
END_YEAR = date.today().year   # current year, updates by itself
OUTPUT_FILE = Path("01_datasets/source_faostat/faostat_production.csv")

# Log in and get a fresh token
user = os.environ["FAOSTAT_USER"]
password = os.environ["FAOSTAT_PASSWORD"]

print("Logging in to FAOSTAT...")
login = requests.post(LOGIN_URL, data={"username": user, "password": password}, timeout=60)
login.raise_for_status()
token = login.json()["AuthenticationResult"]["AccessToken"]

# Call the data endpoint
params = {
    "area": ",".join(AREAS),
    "area_cs": "FAO",
    "element": ELEMENT,
    "item": ",".join(ITEMS),
    "item_cs": "FAO",
    "year": ",".join(str(y) for y in range(START_YEAR, END_YEAR + 1)),
    "show_codes": "true",
    "show_unit": "true",
    "show_flags": "true",
    "show_notes": "true",
    "null_values": "false",
    "output_type": "objects",
    "caching": "false",
}

print("Calling the FAOSTAT API...")
response = requests.get(
    DATA_URL,
    params=params,
    headers={"Authorization": f"Bearer {token}"},
    timeout=300,
)
response.raise_for_status()
payload = response.json()
print("Response keys:", list(payload.keys()))

# Save the raw data
df = pd.DataFrame(payload["data"]).astype(str)
OUTPUT_FILE.parent.mkdir(parents=True, exist_ok=True)
df.to_csv(OUTPUT_FILE, index=False, encoding="utf-8")
print("Saved:", OUTPUT_FILE)

# Quick check
print("Rows:", len(df))
print("Columns:", df.columns.tolist())
print("Last year:", df["Year"].max())
