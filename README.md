# Global Layoffs Data Cleaning & Exploratory Analysis

**Business question** — When and where were the greatest reported job losses, and can each total be reconciled to source records?

Open [index.html](index.html) and choose **Trace undated records**. Blackbaud reported 500 jobs in record 2357. The record has no date. This accounts for the full difference between 383,659 jobs in the overall result and 383,159 assigned to months. Reset to explore countries or industries. The search box filters the ledger and the export.

## Source to output

| Step | Records | Treatment |
|---|---:|---|
| Source | 2,361 | Keep original fields as text and number CSV records from 1 after the header |
| Duplicate copies | 5 | Keep the first occurrence by source_id and log duplicate_of |
| Neither count nor workforce share | 361 | Exclude from analysis with a separate reason |
| Retained | 1,995 | Include reports with at least one usable measure |
| Of those, known headcount | 1,617 | Eligible for reported job totals |
| Of those, percentage only | 378 | Keep counts unknown and report coverage |

[Source CSV](https://github.com/AlexTheAnalyst/MySQL-YouTube-Series/blob/main/layoffs.csv) from Alex The Analyst’s teaching repository. The included snapshot covers 11 March 2020 through 6 March 2023. Both boundary years are partial. These figures describe the dataset and cannot establish a global unemployment rate.

## SQL walkthrough

1. [Stage](sql/01_stage.sql) retains literal NULL strings and blanks. The Python helper packages the input without filtering rows.
2. [Transform](sql/02_model.sql) trims whitespace, normalizes locations, standardizes crypto labels, converts US or ISO dates and parses numbers. It assigns three missing industries only where the company and country yield one known industry. Remaining unknowns stay unclassified. An inferred label is marked in the inferred column.
3. ROW_NUMBER partitions on all nine normalized business attributes. Duplicate status takes priority over missing measures. The [audit](results/03_audit.csv) gives each excluded record a single reason, so 2,361 − 5 − 361 = 1,995.
4. The [monthly query](sql/reports/05_monthly.sql) uses a running sum and a peak rank. January 2023 had 84,714 reported job losses across 227 reports, 166 with headcounts. The [annual company ranking](sql/reports/06_top_companies.sql) keeps ties. The [industry results](results/07_industry.csv) show the proportion of reports with usable headcounts.
5. [Investigate undated events](results/04_undated.csv) before comparing the final cumulative row with [the overall total](results/02_summary.csv). Unknown counts remain null. Percentages relate to different company workforces and cannot be summed.

## Demonstrate the analysis

After the full build, run this in Workbench to see exactly why rows were set aside.

```sql
SELECT reason, COUNT(*) AS records
FROM dk_layoffs.excluded
GROUP BY reason;
```

Explain why excluding events when either measure is missing would discard useful reports. Then compare the top five ranks for 2023. A tie produces more than five companies in a year. The column funds_m is reported funding in millions. The field workforce_share is a fraction, so 0.14 represents 14%.

## Run from the project folder

**Fast demo.** Extract the entire folder to a short path such as `C:\Analytics`. Double-click **index.html** in Edge, Chrome or Firefox. Everything runs locally. No sign-in, server, database or internet connection is needed for the interactive report.

**MySQL Workbench.** Open [sql/run_all.sql](sql/run_all.sql) on a local MySQL 8.0 or 8.4 instance. Run the entire script with no selection. It embeds the input rows and requires permission to create the **dk_layoffs** schema and tables. It replaces the project's demo tables in that schema every time. Use a dedicated sandbox. The first result grid should contain only zeros. The second grid is the dashboard data and the third is the summary. Reports in [sql/reports](sql/reports) can be rerun individually after selecting dk_layoffs. Workbench execution alone does not rewrite the CSV exports.

**Rebuild with Python.** Open a terminal in this folder. The commands below work in Windows PowerShell with Python 3.10–3.12 installed. On macOS or Linux, replace `py` with `python3` and `.venv\Scripts\python` with `.venv/bin/python`.

```powershell
py -m venv .venv
.venv\Scripts\python -m pip install -r requirements.txt
.venv\Scripts\python build.py
.venv\Scripts\python -m unittest discover -s tests -v
```

The default build regenerates the Workbench script and the dashboard from the bundled **MySQL exports**. For a fresh database run, start MySQL locally and use the following command. Substitute a local account with permissions for the demo schema. The password prompt is interactive.

```powershell
.venv\Scripts\python build.py --mysql --host localhost --port 3306 --user root
.venv\Scripts\python -m unittest discover -s tests -v
```

The connected run executes the SQL stages, checks query headers and quality metrics, then refreshes the matching [result files](results) and regenerates the report. The SQL files are the editable source. The first line of each report lists its output columns in order. Keep these aligned if you edit a query. Only the reference CSV is accepted so that input changes cannot silently invalidate the reported numbers. Review the fingerprint and tests before using another extract.

**Verification.** The schema, transformation and report queries ran on MySQL 8.4.13. The database build was repeated in the same sandbox to check reruns. Six unit tests check the packaged SQL and exported results against the source. The optional interactive PyMySQL connection was not tested against a live socket in the build environment.

The included CSVs are for reproducibility. Check the source terms before publishing the raw data or artifacts containing embedded records.
