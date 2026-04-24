-- ============================================================
-- 03 | Final Analysis
-- Dataset: SafeGraph (BigQuery)
-- Purpose: Brand-level visit analysis, state-level pharmacy
--          density, and demographic breakdowns used in
--          the final report.
-- ============================================================


-- ------------------------------------------------------------
-- 1. Total visit counts per pharmacy brand (all U.S.)
--    Ordered by visit volume to surface the most-visited chains
-- ------------------------------------------------------------
SELECT
  t2.brand_name,
  SUM(t1.raw_visit_counts) AS total_raw_visit_counts
FROM `her3-fa25-mgmt58200-final`.`safegraph`.`visits`  AS t1
INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`brands` AS t2
  ON t1.safegraph_brand_ids = t2.safegraph_brand_id
WHERE t2.sub_category = 'Pharmacies and Drug Stores'
GROUP BY t2.brand_name
ORDER BY total_raw_visit_counts DESC;


-- ------------------------------------------------------------
-- 2. Visit counts for Best Value Pharmacies by county & state
-- ------------------------------------------------------------
SELECT
  t4.county,
  t4.state,
  SUM(t1.raw_visit_counts) AS total_raw_visit_counts
FROM `her3-fa25-mgmt58200-final`.`safegraph`.`visits`        AS t1
INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`brands`   AS t2
  ON t1.safegraph_brand_ids = t2.safegraph_brand_id
INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t3
  ON t1.poi_cbg = t3.cbg
INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips` AS t4
  ON SUBSTR(t3.cbg, 1, 2) = t4.state_fips
  AND SUBSTR(t3.cbg, 3, 3) = t4.county_fips
WHERE
  t2.brand_name    = 'Best Value Pharmacies'
  AND t2.sub_category = 'Pharmacies and Drug Stores'
GROUP BY t4.county, t4.state
ORDER BY total_raw_visit_counts DESC;


-- ------------------------------------------------------------
-- 3. Total nationwide visit count for Best Value Pharmacies
-- ------------------------------------------------------------
SELECT SUM(t1.raw_visit_counts) AS total_raw_visit_counts
FROM `her3-fa25-mgmt58200-final`.`safegraph`.`visits`  AS t1
INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`brands` AS t2
  ON t1.safegraph_brand_ids = t2.safegraph_brand_id
WHERE
  t2.brand_name    = 'Best Value Pharmacies'
  AND t2.sub_category = 'Pharmacies and Drug Stores';


-- ------------------------------------------------------------
-- 4. Best Value Pharmacies — visit counts by city
--    (identified by brand ID: SG_BRAND_57671a22de5753d1)
-- ------------------------------------------------------------
SELECT
  t1.city,
  SUM(t1.raw_visit_counts) AS total_raw_visit_counts
FROM `her3-fa25-mgmt58200-final`.`safegraph`.`visits` AS t1
WHERE t1.safegraph_brand_ids LIKE '%SG_BRAND_57671a22de5753d1%'
GROUP BY t1.city
ORDER BY total_raw_visit_counts DESC;


-- ------------------------------------------------------------
-- 5. Best Value Pharmacies — visit counts by county & state
--    (via brand ID join, alternative approach to query 2)
-- ------------------------------------------------------------
SELECT
  t4.county,
  t4.state,
  SUM(t1.raw_visit_counts) AS total_raw_visit_counts
FROM `her3-fa25-mgmt58200-final`.`safegraph`.`visits`        AS t1
INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t3
  ON t1.poi_cbg = t3.cbg
INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips` AS t4
  ON SUBSTR(t3.cbg, 1, 2) = t4.state_fips
  AND SUBSTR(t3.cbg, 3, 3) = t4.county_fips
WHERE t1.safegraph_brand_ids LIKE '%SG_BRAND_57671a22de5753d1%'
GROUP BY t4.county, t4.state
ORDER BY total_raw_visit_counts DESC;


-- ------------------------------------------------------------
-- 6. Pharmacy density by state (per 10,000 residents)
--    Ordered highest to lowest to rank state-level access
-- ------------------------------------------------------------
SELECT
  t2.state,
  (COUNT(DISTINCT t1.safegraph_place_id) / SUM(t3.pop_total)) * 10000
    AS pharmacy_density_per_10000
FROM `her3-fa25-mgmt58200-final`.`safegraph`.`places`        AS t1
INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`brands`   AS t4
  ON t1.safegraph_brand_ids LIKE CONCAT('%', t4.safegraph_brand_id, '%')
INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips` AS t2
  ON t1.region = t2.state
INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t3
  ON SUBSTR(t3.cbg, 1, 2) = t2.state_fips
WHERE t4.sub_category = 'Pharmacies and Drug Stores'
GROUP BY t2.state
ORDER BY pharmacy_density_per_10000 DESC;


-- ------------------------------------------------------------
-- 7. Lower-income population percentage by state
--    Lower income = households earning < $30k/yr
-- ------------------------------------------------------------
SELECT
  t2.state,
  (SUM(
    t1.inc_lt10 + t1.`inc_10-15` + t1.`inc_15-20`
    + t1.`inc_20-25` + t1.`inc_25-30`) * 100.0)
  / SUM(t1.inc_total) AS percentage_lower_income_population
FROM `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t1
INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips`   AS t2
  ON SUBSTR(t1.cbg, 1, 2) = t2.state_fips
GROUP BY t2.state
ORDER BY t2.state;


-- ------------------------------------------------------------
-- 8. Older population percentage by state (age 60+)
-- ------------------------------------------------------------
SELECT
  t2.state,
  (SUM(
    t1.`pop_m_60-61` + t1.`pop_m_62-64` + t1.`pop_m_65-66` + t1.`pop_m_67-69`
    + t1.`pop_m_70-74` + t1.`pop_m_75-79` + t1.`pop_m_80-84` + t1.pop_m_gte85
    + t1.`pop_f_60-61` + t1.`pop_f_62-64` + t1.`pop_f_65-66` + t1.`pop_f_67-69`
    + t1.`pop_f_70-74` + t1.`pop_f_75-79` + t1.`pop_f_80-84` + t1.pop_f_gte85
  ) * 100.0) / SUM(t1.pop_total) AS percentage_older_population
FROM `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t1
INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips`   AS t2
  ON SUBSTR(t1.cbg, 1, 2) = t2.state_fips
GROUP BY t2.state
ORDER BY t2.state;


-- ------------------------------------------------------------
-- 9. Best Value Pharmacies — all county-level visit counts
--    (name-based brand join for cross-validation)
-- ------------------------------------------------------------
SELECT
  t4.county,
  t4.state,
  SUM(t1.raw_visit_counts) AS total_raw_visit_counts
FROM `her3-fa25-mgmt58200-final`.`safegraph`.`visits`        AS t1
INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`brands`   AS t2
  ON t1.safegraph_brand_ids = t2.safegraph_brand_id
INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t3
  ON t1.poi_cbg = t3.cbg
INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips` AS t4
  ON SUBSTR(t3.cbg, 1, 2) = t4.state_fips
  AND SUBSTR(t3.cbg, 3, 3) = t4.county_fips
WHERE t2.brand_name = 'Best Value Pharmacies'
GROUP BY t4.county, t4.state
ORDER BY total_raw_visit_counts DESC;


-- ------------------------------------------------------------
-- 10. Census block groups (CBG) and population for Texas
--     Used to validate state-level demographic joins
-- ------------------------------------------------------------
SELECT
  t1.cbg,
  t1.pop_total
FROM `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t1
INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips`   AS t2
  ON SUBSTR(t1.cbg, 1, 2) = t2.state_fips
  AND t2.state = 'TX'
ORDER BY t1.pop_total;
