# Deposit Flight Radar

Which US bank branches are losing deposits, and how much will each branch hold in 2027?

Business Intelligence & Data Analytics (IS 350) team project. Full plan: [docs/BI_Project_Roadmap.pdf](docs/BI_Project_Roadmap.pdf).

## Workflow

Raw CSV and Excel → SSIS → SQL Server (`DepositDW`) → Python ML → SSIS → Power BI → Report

## Folders

| Folder | Content | Owner |
|---|---|---|
| `data/raw/` | Raw source files (never edit) | Moaaz |
| `sql/` | Database scripts, `DepositDW.bak` | Marwan |
| `ssis/` | SSIS project `DepositETL` | Mostafa, Kareem |
| `ml/` | Notebook, ML input and forecast CSV | Moaaz |
| `powerbi/` | `DepositRadar.pbix` | Hazem |
| `docs/` | Roadmap, report, `screenshots/<name>/` | Hazem |

Edit only your own folder.

## Data

| Files | Source | Rows |
|---|---|---|
| `SOD_<year>_p<n>.csv` (40 files) | FDIC Summary of Deposits API, 10,000 rows per page | 2022: 79,172 · 2023: 77,770 · 2024: 76,727 · 2025: 76,097 · 2026: 75,859 · total 385,625 |
| `laucnty21.xlsx` to `laucnty25.xlsx` | BLS county unemployment, annual averages | about 3,220 each |

- `DEPSUMBR` (branch deposits) and `ASSET` (bank assets) are in thousands of dollars.
- Re-download the FDIC files: `python data/download_sod.py`
- BLS files: download in a browser from `https://www.bls.gov/lau/laucnty21.xlsx` (change the year). BLS blocks scripts.

## Setup

1. Clone to `C:\bi-project\` (same path on every laptop, so SSIS file paths match).
2. SQL Server: server `localhost`, database `DepositDW`.
3. Pull before you start. Push after each finished task.
4. `.pbix` and `.bak` files use Git LFS. Run `git lfs install` once.
