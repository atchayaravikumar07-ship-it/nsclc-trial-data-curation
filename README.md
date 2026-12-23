# NSCLC Clinical Trial Data Curation and Analysis

**Prepared by:** Atchaya Ravikumar | **Date:** December 2026

Public data from ClinicalTrials.gov, cleaned and checked with SQL, cross-checked in Python and summarised in a Power BI dashboard, to answer one question: **what does the landscape of interventional non-small cell lung cancer (NSCLC) trials look like?**

I chose NSCLC because my M.Sc. thesis was on lung cancer cells. The project takes messy public registry data and turns it into something a reader can trust and use, while keeping a record of every change.

## Summary

- Downloaded **2,710 interventional NSCLC trials** from ClinicalTrials.gov (start date from January 2021 onwards).
- Loaded the raw file into PostgreSQL and never edited it. All fixes went into a separate clean table.
- Added readable phase labels, a start year, an India-site flag and grouped sponsor names.
- Labelled a random sample of 40 trials by hand (drug type, endpoint, biomarker) and compared my labels with simple SQL keyword rules.
- Summarised the data by phase, status, start year, sponsor and India participation, and built a Power BI dashboard from the clean table.
- Repeated the main counts in Python (pandas, matplotlib) to cross-check the SQL results, and added enrolment statistics and a simple trend line.

## Dashboard

![NSCLC trial dashboard](powerbi_dashboard/dashboard.png)

The dashboard (`powerbi_dashboard/nsclc_dashboard.pbix`, built in Power BI Desktop) has four headline cards, five charts and three slicers (status, phase and India site), so a reader can filter the whole page. The cards come from four simple measures: total trials (2,710), recruiting trials (1,028), Phase 3 trials (309) and trials with an Indian site (46). Every number on the dashboard matches the SQL results in this repository.

## Key findings

| Area | Result |
|---|---|
| Trials analysed | 2,710 (all interventional) |
| Most common phase | Phase 2, with 1,016 trials (37.5%) |
| Early-stage trials | 924 trials (34.1%) are Phase 1, Phase 1/2 or Early Phase 1 |
| Phase 3 trials | 309 (11.4%) |
| Recruiting now | 1,028 trials (37.9%); a further 408 (15.1%) have not started recruiting |
| Stopped early | 222 terminated (8.2%) and 86 withdrawn (3.2%) |
| Top sponsor | AstraZeneca, 54 trials |
| Trials with a site in India | 46 (1.7%), of which 35 are Phase 3 |

A few things stood out:

- **Many top sponsors are hospitals and universities.** Of the ten sponsors with the most trials, five are Chinese hospitals or universities, four are large drug companies and one is a US cancer centre.
- **India mostly takes part in late-stage trials.** 35 of the 46 India trials are Phase 3, which means 35 of all 309 Phase 3 trials (11.3%) list an Indian site.
- **Trial starts dipped, then rose.** Counts were 428 in 2021, fell to 391 in 2023, and reached 529 in 2026. Some 2026 trials are planned and not yet started, so the 2026 figure is not a count of trials already under way.

### Trials by phase

![Trials by phase](outputs/trials_by_phase.png)

| Phase | Trials | Share |
|---|---|---|
| Phase 2 | 1,016 | 37.5% |
| Phase 1 | 510 | 18.8% |
| Phase 1/2 | 379 | 14.0% |
| Not applicable | 374 | 13.8% |
| Phase 3 | 309 | 11.4% |
| Phase 2/3 | 48 | 1.8% |
| Phase 4 | 39 | 1.4% |
| Early Phase 1 | 35 | 1.3% |

"Not applicable" is used by the registry for trials where phases do not apply, such as radiation, device or procedure studies.

### Trials by status

![Trials by status](outputs/trials_by_study_status.png)

| Status | Trials |
|---|---|
| Recruiting | 1,028 |
| Not yet recruiting | 408 |
| Active, not recruiting | 367 |
| Unknown | 357 |
| Terminated | 222 |
| Completed | 213 |
| Withdrawn | 86 |
| Enrolling by invitation | 18 |
| Suspended | 11 |

### Trials by start year

![Trials by start year](outputs/trials_by_start_year.png)

| Start year | Trials |
|---|---|
| 2021 | 428 |
| 2022 | 414 |
| 2023 | 391 |
| 2024 | 457 |
| 2025 | 467 |
| 2026 | 529 |
| 2027 (anticipated) | 24 |

The 24 trials with a 2027 start date have an anticipated date in the registry. I kept them and marked them in the chart.

### Top 10 sponsors

![Top 10 sponsors](outputs/top10_sponsors.png)

Genentech is grouped with Roche and Seagen with Pfizer. Hospitals and universities are left as separate sponsors. The chart shows the ten sponsors with the most trials, so it does not describe the whole field.

### Trials with a site in India

![Trials with an Indian site, by phase](outputs/trials_india_by_phase.png)

| Phase | Trials |
|---|---|
| Phase 3 | 35 |
| Phase 4 | 4 |
| Phase 1 | 2 |
| Phase 2 | 2 |
| Phase 2/3 | 2 |
| Not applicable | 1 |

A trial is counted if any of its listed sites is in India. Most of these are multi-country trials.

## Hand curation and rule check

The registry does not state drug type, endpoint category or biomarker in a clean field, so I read **40 randomly selected trials** and labelled each one myself:

- **Drug type:** chemotherapy, targeted therapy, immunotherapy, combination, radiation or procedure, other
- **Endpoint category:** overall survival (OS), progression-free survival (PFS), objective response rate (ORR), other
- **Biomarker:** EGFR, ALK, PD-L1, KRAS, none mentioned, other

I used "Unclear" when the record did not say, instead of guessing.

I then wrote simple SQL keyword rules for the same three fields and checked how often they matched my labels:

| Field | Rule matched my label | Agreement |
|---|---|---|
| Endpoint | 38 of 40 | 95% |
| Biomarker | 37 of 40 | 92.5% |
| Drug type | 26 of 40 | 65% |

What this showed:

- Keyword rules work well when the answer is a clear word, such as the endpoint.
- Drug type was the weakest. The rule called any trial with two or more listed interventions a combination, read only the interventions column and not the title, and knew only a short list of drug names.
- The biomarker result looks high partly because most sampled trials mention no biomarker. One rule error came from a title that mentioned earlier PD-L1 treatment and not a PD-L1 selection criterion.
- A small sample and my own judgement are limits, so a person is still needed for context-heavy fields.

## Python cross-check and extra analysis

The notebook `python/nsclc_python_analysis.ipynb` (pandas, NumPy, matplotlib) repeats the main SQL counts as an independent check and adds enrolment statistics and a simple trend line.

1. **Load:** read `clean_studies.csv` with pandas and checked the shape: 2,710 rows and 19 columns.
2. **Data-quality problem found:** my first Python run did not match SQL. Phase counts added up to 2,702 instead of 2,710, and the India count was 44 instead of 46. The cause was 8 trials whose long text fields contained line breaks, which broke the CSV export and shifted their columns. I fixed it at the source by re-exporting the table from PostgreSQL with text fields quoted and line breaks removed, so the notebook no longer needs a workaround.
3. **Cross-check:** after the fix, the Python counts match SQL: [CONFIRM AFTER RE-RUN: Phase 2 = 1,016, Phase 3 = 309, Phase 2/3 = 48, Phase 4 = 39, status and start-year counts, AstraZeneca = 54, India sites = 46 with 35 in Phase 3].
4. **Charts:** two matplotlib charts, `outputs/trials_by_phase_python.png` and `outputs/trials_by_year_python.png`.
5. **Enrolment statistics:** converted enrolment to numbers, left out withdrawn trials (they usually have no participants), and calculated count, mean, median and standard deviation by phase. Median enrolment rises from [CONFIRM: 30] in Early Phase 1 to [CONFIRM: 390] in Phase 3. Using the IQR rule (Q1, Q3 and the 1.5 × IQR limit), [CONFIRM: 275] large trials are outliers, which pulls the means above the medians.
6. **Trend line:** fitted a straight line to the six full years, 2021 to 2026, with `np.polyfit`. The slope is about [CONFIRM: +21.0] trials per year. This only describes the six data points and is not a forecast. It also includes planned 2026 trials that have not started.

## Method

1. **Download:** searched ClinicalTrials.gov for non-small cell lung cancer, interventional studies, start date from 1 January 2021, and downloaded all 2,710 studies as CSV.
2. **Load:** imported the file into PostgreSQL as `raw_studies`, with every column as text so no value is changed on import. The row count matched the download.
3. **Check:** confirmed all studies are interventional, found no missing start dates or enrollment values, and reviewed the 9 statuses and 8 phase values.
4. **Clean:** built `clean_studies` from the raw table with trimmed text, a numeric enrollment column, a start year, an India-site flag and readable phase labels.
5. **Validate the India flag:** a strict rule counts "India" only as a whole country name. A looser search returned 147 matches, 113 of which were the US state of Indiana, so the strict rule was used (46 trials). I read all 46 to confirm each lists a real Indian site.
6. **Group sponsors:** checked the top sponsors for duplicate spellings and grouped Genentech with Roche (19 trials) and Seagen with Pfizer (45 trials).
7. **Curate and compare:** labelled the 40-trial sample by hand and compared it with the SQL rules.
8. **Analyse:** wrote summary queries and charted the results.
9. **Dashboard:** exported a trimmed version of the clean table, loaded it into Power BI Desktop, wrote four measures and built the cards, charts and slicers. I checked every figure against the SQL results.
10. **Cross-check in Python:** re-exported the clean table with quoted text fields, repeated the main counts in pandas, and added enrolment statistics and a descriptive trend line.

The full record of changes, with row counts at each step, is in [`docs/cleaning_log.md`](docs/cleaning_log.md).

## Repository contents

```
├── README.md
├── data_raw/
│   └── NSCLC_raw.csv                    original download, unedited
├── data_clean/
│   ├── clean_studies.csv                cleaned table with phase groups, India flag and sponsor groups
│   ├── clean_studies_for_powerbi.csv    trimmed version used by the dashboard
│   └── curation_sample_filled.csv       40 trials with my hand labels
├── sql/
│   ├── 01_setup_and_clean.sql           raw table, checks, clean table, sponsor groups
│   └── 02_curation_and_analysis.sql     curation sample, rule check, summary queries
├── python/
│   └── nsclc_python_analysis.ipynb      pandas cross-check, enrolment statistics, trend line
├── docs/
│   └── cleaning_log.md                  what I changed, why, and how many rows
├── outputs/                             result tables (CSV) and charts (PNG), including the two Python charts
└── powerbi_dashboard/
    ├── dashboard.png                    screenshot of the dashboard
    └── nsclc_dashboard.pbix             Power BI file
```

## How to reproduce

You need PostgreSQL and pgAdmin. Power BI Desktop (free, Windows) is only needed to open the dashboard. Python 3 with pandas, NumPy and matplotlib is only needed for the notebook.

1. Create a database named `nsclc_trials`.
2. Run `sql/01_setup_and_clean.sql`. Import `data_raw/NSCLC_raw.csv` into `raw_studies` when the script says so (csv, header on, comma delimiter, UTF8).
3. Run `sql/02_curation_and_analysis.sql`. The curation sample uses `random()`, so a rerun gives different trials. To repeat my comparison, load `data_clean/curation_sample_filled.csv` into `curation_labels` instead of creating a new sample.
4. Row counts to check: 2,710 raw and clean rows, 46 India-flagged trials, and phase groups that add up to 2,710.
5. To open the dashboard, open `powerbi_dashboard/nsclc_dashboard.pbix` in Power BI Desktop. If it cannot find the data, point the data source to `data_clean/clean_studies_for_powerbi.csv`.
6. To repeat the Python check, open `python/nsclc_python_analysis.ipynb` (for example in Google Colab), upload `data_clean/clean_studies.csv` and run the cells in order. The phase groups should add up to 2,710 and the India count should be 46.

## Limitations

- ClinicalTrials.gov data is entered by sponsors and investigators. Records can be incomplete or out of date, and 357 trials have an "unknown" status.
- Sponsor names were only merged for Roche with Genentech and Pfizer with Seagen. Other related organisations may still appear separately.
- The 408 "not yet recruiting" trials and the 24 trials starting in 2027 have anticipated dates, not actual ones.
- A trial is counted as an India trial if any site is in India, so this is not a measure of how many patients India enrolls.
- The curation sample is small (40 trials) and the labels are my own judgement. The keyword rules are deliberately simple.
- The dashboard uses a trimmed export of the clean table, so it leaves out long text fields such as locations and outcomes.
- Withdrawn trials usually have no enrolled participants, so they are left out of the enrolment statistics.
- The trend line uses only six full years, so it describes the past and cannot predict future trial numbers.
- This is a snapshot from December 2026. The registry changes daily.

## Tools and skills shown

PostgreSQL, SQL (joins, grouping, `CASE`, regular expressions, `CREATE TABLE AS`), pgAdmin, Excel, Power BI (cards, charts, slicers and simple DAX measures), Python (pandas, NumPy, matplotlib), Git/GitHub, descriptive statistics (mean, median, standard deviation, IQR outliers, simple linear trend), data cleaning and validation, cross-checking results across two tools, data curation, comparing rules with manual review, documentation and reproducibility.

## Note on AI assistance

AI assistance was used for the Python part of this project only: it helped me debug the pandas and matplotlib code in `python/nsclc_python_analysis.ipynb`. I ran the notebook, checked every output against my SQL results, and found and fixed the CSV export problem that made the first Python counts differ from SQL.

All other work was done by me: the data download, the PostgreSQL cleaning and validation, the 40-trial hand labelling and rule check, the sponsor grouping, the Power BI dashboard and all documentation.
