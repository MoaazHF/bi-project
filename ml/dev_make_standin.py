# DEV ONLY: builds a stand-in for Marwan's dbo.vw_BranchYear from raw SOD, same 9 columns.
# Delete once ml/vw_BranchYear.csv (real export) exists. Never submit numbers from this file.
# PrevYearUnemploymentRate is left empty: BLS files are joined in SSIS, not here.
import glob
import pandas as pd

cols = ["YEAR", "UNINUMBR", "DEPSUMBR", "BKMO", "ASSET", "BRSERTYP", "SIMS_ESTABLISHED_DATE", "STALPBR"]
raw = pd.concat(pd.read_csv(f, usecols=cols) for f in sorted(glob.glob("data/raw/SOD_*.csv")))

out = pd.DataFrame({
    "UNINUMBR": raw["UNINUMBR"],
    "Year": raw["YEAR"],
    "Deposits": raw["DEPSUMBR"] * 1000,
    "IsMainOffice": raw["BKMO"],
    "SizeBand": pd.cut(raw["ASSET"], [-1, 1_000_000, 10_000_000, 100_000_000, float("inf")],
                       labels=["under $1B", "$1B-10B", "$10B-100B", "over $100B"], right=False),
    "ServiceType": raw["BRSERTYP"],
    "EstablishedDate": pd.to_datetime(raw["SIMS_ESTABLISHED_DATE"], format="%m/%d/%Y", errors="coerce").dt.date,
    "State": raw["STALPBR"],
    "PrevYearUnemploymentRate": pd.NA,
})
out.to_csv("ml/vw_BranchYear_standin.csv", index=False)
print(len(out), "rows;", out.duplicated(["UNINUMBR", "Year"]).sum(), "duplicate branch-years")
