# Dataset Schema — SafeGraph (BigQuery)

This document describes the SafeGraph tables and the specific fields used across the SQL queries in this project.

---

## Table: `safegraph.brands`

Stores brand-level metadata for businesses in the SafeGraph dataset.

| Field | Type | Description |
|-------|------|-------------|
| `safegraph_brand_id` | STRING | Unique identifier for each brand (e.g., `SG_BRAND_57671a22de5753d1`) |
| `brand_name` | STRING | Human-readable brand name (e.g., `Best Value Pharmacies`) |
| `top_category` | STRING | Broad NAICS-based category |
| `sub_category` | STRING | Narrower category (e.g., `Pharmacies and Drug Stores`) |

---

## Table: `safegraph.places`

Place-level location data for individual business locations.

| Field | Type | Description |
|-------|------|-------------|
| `safegraph_place_id` | STRING | Unique identifier for each physical location |
| `safegraph_brand_ids` | STRING | Brand ID(s) associated with this place |
| `top_category` | STRING | Category of the place |
| `sub_category` | STRING | Subcategory of the place |
| `street_address` | STRING | Street address |
| `city` | STRING | City |
| `region` | STRING | State abbreviation (e.g., `TX`) |

---

## Table: `safegraph.visits`

Foot traffic / visit count data per place per time period.

| Field | Type | Description |
|-------|------|-------------|
| `safegraph_place_id` | STRING | Links to `places.safegraph_place_id` |
| `safegraph_brand_ids` | STRING | Brand ID for the visited location |
| `raw_visit_counts` | INTEGER | Number of visits recorded |
| `poi_cbg` | STRING | Census Block Group (CBG) code of the point of interest |
| `city` | STRING | City of the visited place |

---

## Table: `safegraph.cbg_demographics`

U.S. Census-derived demographic data at the Census Block Group (CBG) level.

| Field | Type | Description |
|-------|------|-------------|
| `cbg` | STRING | 12-digit FIPS Census Block Group code |
| `pop_total` | INTEGER | Total population |
| `inc_total` | INTEGER | Total households with income data |
| `inc_lt10` | INTEGER | Households earning < $10,000/yr |
| `inc_10-15` | INTEGER | Households earning $10,000–$14,999/yr |
| `inc_15-20` | INTEGER | Households earning $15,000–$19,999/yr |
| `inc_20-25` | INTEGER | Households earning $20,000–$24,999/yr |
| `inc_25-30` | INTEGER | Households earning $25,000–$29,999/yr |
| `inc_30-35` | INTEGER | Households earning $30,000–$34,999/yr |
| `inc_35-40` | INTEGER | Households earning $35,000–$39,999/yr |
| `inc_40-45` | INTEGER | Households earning $40,000–$44,999/yr |
| `inc_45-50` | INTEGER | Households earning $45,000–$49,999/yr |
| `inc_50-60` | INTEGER | Households earning $50,000–$59,999/yr |
| `inc_60-75` | INTEGER | Households earning $60,000–$74,999/yr |
| `inc_75-100` | INTEGER | Households earning $75,000–$99,999/yr |
| `inc_100-125` | INTEGER | Households earning $100,000–$124,999/yr |
| `inc_125-150` | INTEGER | Households earning $125,000–$149,999/yr |
| `inc_150-200` | INTEGER | Households earning $150,000–$199,999/yr |
| `inc_gte200` | INTEGER | Households earning ≥ $200,000/yr |
| `pop_m_60-61` | INTEGER | Male population aged 60–61 |
| `pop_m_62-64` | INTEGER | Male population aged 62–64 |
| `pop_m_65-66` | INTEGER | Male population aged 65–66 |
| `pop_m_67-69` | INTEGER | Male population aged 67–69 |
| `pop_m_70-74` | INTEGER | Male population aged 70–74 |
| `pop_m_75-79` | INTEGER | Male population aged 75–79 |
| `pop_m_80-84` | INTEGER | Male population aged 80–84 |
| `pop_m_gte85` | INTEGER | Male population aged 85+ |
| `pop_f_60-61` | INTEGER | Female population aged 60–61 |
| `pop_f_62-64` | INTEGER | Female population aged 62–64 |
| `pop_f_65-66` | INTEGER | Female population aged 65–66 |
| `pop_f_67-69` | INTEGER | Female population aged 67–69 |
| `pop_f_70-74` | INTEGER | Female population aged 70–74 |
| `pop_f_75-79` | INTEGER | Female population aged 75–79 |
| `pop_f_80-84` | INTEGER | Female population aged 80–84 |
| `pop_f_gte85` | INTEGER | Female population aged 85+ |

---

## Table: `safegraph.cbg_fips`

Maps FIPS codes to human-readable county and state names.

| Field | Type | Description |
|-------|------|-------------|
| `state_fips` | STRING | 2-digit state FIPS code (e.g., `48` for Texas) |
| `county_fips` | STRING | 3-digit county FIPS code |
| `state` | STRING | State abbreviation (e.g., `TX`) |
| `county` | STRING | County name (e.g., `Harris County`) |

---

## Join Logic

The standard join used to link visits → demographics → geography:

```sql
-- CBG code structure: first 2 digits = state FIPS, next 3 digits = county FIPS
SUBSTR(cbg, 1, 2) = cbg_fips.state_fips
AND SUBSTR(cbg, 3, 3) = cbg_fips.county_fips

-- Alternative (used in some queries):
SUBSTRING(cbg, 1, 5) = CONCAT(state_fips, county_fips)
```

---

## Derived Metrics

| Metric | Formula |
|--------|---------|
| Pharmacies per 10,000 residents | `COUNT(DISTINCT safegraph_place_id) * 10000.0 / SUM(pop_total)` |
| Pharmacies per 1,000 residents | `COUNT(DISTINCT safegraph_place_id) * 1000.0 / SUM(pop_total)` |
| Lower-income population % | `SUM(inc_lt10 + inc_10-15 + inc_15-20 + inc_20-25 + inc_25-30) * 100.0 / SUM(inc_total)` |
| Older population % (60+) | `SUM(all age 60+ fields) * 100.0 / SUM(pop_total)` |
| Estimated median income | Weighted midpoint of each income bracket × household count |
| Pearson correlation | `CORR(x, y)` — BigQuery built-in aggregate function |
