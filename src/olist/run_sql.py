"""Run every query of a .sql file on the CSV files and print the results.

    python -m olist.run_sql sql/queries.sql
"""
import os
import sys
from pathlib import Path

import duckdb

ROOT = Path(__file__).resolve().parents[2]


def main():
    script = Path(sys.argv[1]).resolve()
    os.chdir(ROOT)  # the queries use paths relative to the project root
    con = duckdb.connect()
    for n, statement in enumerate(con.extract_statements(script.read_text(encoding="utf-8")), 1):
        print(f"\n--- {script.name}, query {n}")
        print(con.execute(statement).df().head(30).to_string(index=False))


if __name__ == "__main__":
    main()
