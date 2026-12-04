"""Download FDIC Summary of Deposits (one row per bank branch) for 2022-2026.

Saves raw API pages unchanged to data/raw/SOD_<year>_p<page>.csv (10,000 rows per page).
Run: python data/download_sod.py
"""
from pathlib import Path

import requests

URL = "https://api.fdic.gov/banks/sod"
YEARS = range(2022, 2027)
PAGE_SIZE = 10000
RAW = Path(__file__).parent / "raw"
RAW.mkdir(exist_ok=True)

for year in YEARS:
    page, offset = 1, 0
    while True:
        r = requests.get(URL, params={"filters": f"YEAR:{year}", "limit": PAGE_SIZE,
                                      "offset": offset, "format": "csv"}, timeout=120)
        r.raise_for_status()
        if r.text.count("\n") <= 1:  # header only: no more rows
            break
        (RAW / f"SOD_{year}_p{page}.csv").write_text(r.text, encoding="utf-8")
        print(f"{year} page {page} saved")
        page, offset = page + 1, offset + PAGE_SIZE
