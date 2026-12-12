# Reproduce the Medicaid comparisons

The [HHS HCPCS release](https://opendata.hhs.gov/datasets/medicaid-provider-spending/) covers outpatient and professional claim lines, including managed care and CHIP, from January 2018 through December 2024. HHS describes 2024 as preliminary. The public file omits low-volume cells. Each cell groups a billing field, servicing field, procedure code and month. Counts of claim lines cannot establish hours worked or distinct claims.

## Work from the small files

Each task has an [evidence CSV](evidence/). Monetary columns are integer US cents. Preserve signed values. The extracts exclude provider identifiers and patient counts.

- **d001–d007.** Each year has 12 monthly summary rows. The candidate rows repeat individual cells already included in the summaries. Use them only for the separate high-value and repeated-eight tests. The HHS [chart file](https://opendata.hhs.gov/data/examples/medicaid-provider-spending/2026-02-09/monthly-spending.json) covers October 2018 through September 2024. Blank chart fields indicate months outside the example. The comparison uses cells with both provider fields populated. A match tests the calculation against the publisher’s example and cannot establish accuracy of the underlying submissions.
- **d008–d015.** Each code has a row for the [February mirror](https://huggingface.co/datasets/cfahlgren1/medicaid-provider-spending/blob/3f714b63b822b11f836f3672244f5eea6ebc46bf/medicaid-provider-spending.parquet) and one for the HHS snapshot downloaded December 11, 2026 Central. The mirror is a third-party copy. Both cover the same seven years. Derive the billing-only amount by subtracting the no-billing and both-ID groups from the total. Blank billing includes cells where both fields are blank. A populated field does not establish a valid identifier.

### How to interpret the screen

The repeated-eight test is exploratory. It was chosen after inspecting large cells. [CMS guidance](https://www.medicaid.gov/tmsis/dataguide/v4/technical-instructions/reporting-reminder-8-filling-and-9-filling-continuous-data-elements-in-t-msis/) describes full-width repeated eights as one way to represent an inapplicable value. The [documented payment field](https://www.medicaid.gov/tmsis/dataguide/v3/data-elements/cot003178/) has 11 integer digits plus two decimal places. The test uses a shorter pattern of nine integer digits plus two decimals. A match does not prove that a placeholder appeared in a claim line. Keep the published sums unchanged.

[California’s service-code table on page 3](https://www.dhcs.ca.gov/wp-content/uploads/2025/10/EVV-Provider-Types-and-Codes.pdf#page=3) lists Z9525 for in-home personal care. The HHS file lacks a state field, so that reference cannot establish the origin of any cell. Neither unusually large amounts nor snapshot differences alone establish an incorrect payment.

## Rebuild from pinned inputs

Use Python 3 with DuckDB 1.4.4 and an empty working directory. Copy the three files in [reproduce](reproduce/) there. The HHS download needs 3.1 GB. Comparing snapshots also requires 2.94 GB for the mirror. Stop on a digest mismatch and treat any changed source as a separate version.

For either set of tasks download the current HHS file.

```sh
set -e
curl -fsSL https://stopendataprod.blob.core.windows.net/datasets/medicaid-provider-spending/2026-02-09/dataset/medicaid-provider-spending.parquet -o hhs.parquet
echo 'f646d426126638dd0177cb14a86bfe7d7e9ed6b081a3e1c270bfe5070fb3fb94  hhs.parquet' | shasum -a 256 -c -
```

For the year tasks also fetch the chart. [The year query](reproduce/years.sql) rounds each cell to cents, groups all months, joins the chart and selects candidates separately.

```sh
set -e
curl -fsSL https://opendata.hhs.gov/data/examples/medicaid-provider-spending/2026-02-09/monthly-spending.json -o hhs-monthly.json
echo '85a5c8b6cdd3ccec9f72c5cdaec702cbe7f8a92040048e0b511c38a0feca088c  hhs-monthly.json' | shasum -a 256 -c -
python3 -c "import duckdb; duckdb.execute(open('years.sql').read())"
```

For the code tasks fetch the mirror. [The code query](reproduce/codes.sql) uses all rows for each exact code in each file and rounds each reported amount to cents before summing.

```sh
set -e
curl -fsSL https://huggingface.co/datasets/cfahlgren1/medicaid-provider-spending/resolve/3f714b63b822b11f836f3672244f5eea6ebc46bf/medicaid-provider-spending.parquet -o feb.parquet
echo 'a998e5ae11a391f1eb0d8464b3866a3ee7fe18aa13e56d411c50e72e3a0e35c7  feb.parquet' | shasum -a 256 -c -
python3 -c "import duckdb; duckdb.execute(open('codes.sql').read())"
```

Run `python3 split.py` after either query or both. The [splitter](reproduce/split.py) writes a CSV per year or code to a fresh working folder’s `evidence/` directory. Compare those files with the project copies. The HHS monthly results, selected cells and code totals were cross-checked with a second full download and a separate PyArrow and NumPy calculation. Historical comparison figures came from the first full mirror scan.
