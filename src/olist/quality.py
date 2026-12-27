"""Data quality checks: run them on every new extract before analysing it.

    python -m olist.quality            # prints a report, exits with error code if a check fails
"""
import sys
from pathlib import Path

import pandas as pd

DATA = Path(__file__).resolve().parents[2] / "data"


def check(df: pd.DataFrame) -> pd.DataFrame:
    """Each check returns the number of offending rows (0 = OK)."""
    checks = {
        "duplicate (order_id, order_item_id)":
            int(df.duplicated(["order_id", "order_item_id"]).sum()) if "order_item_id" in df else 0,
        "negative or zero price": int((df["price"] <= 0).sum()),
        "negative freight": int((df["freight_value"] < 0).sum()) if "freight_value" in df else 0,
        "delivered before purchase":
            int((pd.to_datetime(df["order_delivered_customer_date"])
                 < pd.to_datetime(df["order_purchase_timestamp"])).sum()),
        "missing customer_unique_id": int(df["customer_unique_id"].isna().sum()),
        "review score outside 1-5":
            int((~df["review_score"].dropna().between(1, 5)).sum()) if "review_score" in df else 0,
    }
    return pd.DataFrame({"check": list(checks), "failing_rows": list(checks.values())})


def main():
    report = check(pd.read_csv(DATA / "olist_clean.csv", low_memory=False))
    print(report.to_string(index=False))
    sys.exit(int(report["failing_rows"].sum() > 0))


if __name__ == "__main__":
    main()
