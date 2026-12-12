"""Run from the folder containing years.csv, codes.csv or both."""
import csv
from pathlib import Path
from collections import defaultdict

out = Path("evidence")
out.mkdir(exist_ok=True)
for table in ("years", "codes"):
    src = Path(f"{table}.csv")
    if not src.is_file():
        continue
    groups = defaultdict(list)
    with src.open(newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        fields = reader.fieldnames
        for row in reader:
            key = row["month"][:4] if table == "years" else row["code"]
            assert key.isalnum()
            groups[key].append(row)
    assert len(groups) == (7 if table == "years" else 8)
    for key, rows in groups.items():
        if table == "years":
            assert [r["month"] for r in rows if r["kind"] == "summary"] == [
                f"{key}-{i:02}" for i in range(1, 13)]
        else:
            assert [r["snapshot"] for r in rows] == ["mirror", "hhs"]
        with (out / f"{key}.csv").open("w", newline="", encoding="utf-8") as f:
            writer = csv.DictWriter(f, fieldnames=fields, lineterminator="\n")
            writer.writeheader()
            writer.writerows(rows)
