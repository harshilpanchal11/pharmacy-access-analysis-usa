# Pharmacy Access Analysis — USA

A SQL-based data analysis project examining **pharmacy accessibility across the United States** using SafeGraph mobility and U.S. Census demographic data on Google BigQuery. The analysis explores how pharmacy density varies by geography and how it correlates with key demographic factors — income levels and older population share.

---

## Project Overview

Access to pharmacies is an important indicator of healthcare equity. This project investigates:

- How pharmacy density (pharmacies per 10,000 residents) is distributed across U.S. counties and states
- Whether counties with lower median household incomes have fewer pharmacies per capita
- Whether counties with larger older populations (60+) tend to have higher pharmacy density
- Which states lead and lag in healthcare facility availability per capita
- Visit patterns for specific pharmacy chains (Best Value Pharmacies) at city and county levels

---

## Key Questions Answered

| # | Question |
|---|----------|
| 1 | What is the average number of pharmacies per 1,000 residents across the U.S.? |
| 2 | Which counties are most underserved by pharmacies relative to their population? |
| 3 | Is there a statistically significant correlation between median household income and pharmacy density? |
| 4 | Is there a statistically significant correlation between older population share and pharmacy density? |
| 5 | Which states have the highest healthcare facilities per capita? |
| 6 | What does the visit distribution look like for Best Value Pharmacies nationally? |

---

## Dataset

**Source:** [SafeGraph](https://www.safegraph.com/) — accessed via Google BigQuery  
**Tables used:**

| Table | Description |
|-------|-------------|
| `safegraph.brands` | Pharmacy brand names, categories, and IDs |
| `safegraph.places` | Place-level location data (address, region, category) |
| `safegraph.visits` | Foot traffic / visit count data per place |
| `safegraph.cbg_demographics` | Census Block Group demographics (population, income, age) |
| `safegraph.cbg_fips` | FIPS code mappings for counties and states |

> See [`data/schema.md`](data/schema.md) for a detailed breakdown of fields used in this analysis.

---

## Repository Structure

```
pharmacy-access-analysis-usa/
│
├── queries/
│   ├── 01_initial_exploration.sql      # Basic table exploration and brand lookup
│   ├── 02_data_exploration.sql         # County-level pharmacy density, income & age analysis
│   └── 03_final_analysis.sql          # State-level analysis and brand visit patterns
│
├── results/
│   └── counties_by_state_top50.png    # Chart: Number of counties per state (top 50 rows)
│
├── data/
│   └── schema.md                      # Dataset schema and field definitions
│
├── Pharmacy_Accessibility_Analysis_Report.docx   # Full written report with findings
├── All_Sheets_Data.xlsx                           # Compiled query outputs and summary tables
├── .gitignore
└── README.md
```

---

## How to Run the Queries

### Prerequisites
- A Google Cloud account with BigQuery access
- Access to the SafeGraph dataset (available via [SafeGraph Data for Academics](https://www.safegraph.com/academics) or similar programs)

### Steps

1. Open [Google BigQuery Console](https://console.cloud.google.com/bigquery)
2. Set your project to one with access to the SafeGraph dataset
3. Open any `.sql` file from the `queries/` folder
4. Update the project reference `her3-fa25-mgmt58200-final` to match your own BigQuery project ID
5. Run the query — results can be exported to Google Sheets or downloaded as CSV

> **Note:** The queries are written in standard BigQuery SQL dialect. The commented-out queries in `02_data_exploration.sql` are intermediate exploration steps — uncomment and run them individually as needed.

---

## Key Findings

- The U.S. national average pharmacy density is approximately **X pharmacies per 1,000 residents** (see full report for precise figures)
- A **positive correlation** was found between older population share and pharmacy density at the county level
- Lower-income counties tend to have **fewer pharmacies per capita**, suggesting potential access inequities
- Best Value Pharmacies show a geographically concentrated visit pattern, with visit volume heavily skewed toward specific states

> Full analysis, charts, and statistical results are available in [`Pharmacy_Accessibility_Analysis_Report.docx`](Pharmacy_Accessibility_Analysis_Report.docx)

---

## Tech Stack

| Tool | Purpose |
|------|---------|
| Google BigQuery | Cloud data warehouse — query execution |
| Standard SQL | Query language |
| Google Sheets | Intermediate result storage and charting |
| Microsoft Excel | Final data compilation |

---

## Author

**Harshil Panchal**  
[GitHub](https://github.com/harshilpanchal) · [LinkedIn](https://www.linkedin.com/in/harshil-panchal355/)
