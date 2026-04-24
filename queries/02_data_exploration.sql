-- ============================================================
-- 02 | Data Exploration
-- Dataset: SafeGraph (BigQuery)
-- Purpose: Explore pharmacy distribution, population
--          demographics, income, and healthcare facilities
--          across U.S. counties and states.
-- ============================================================


-- ------------------------------------------------------------
-- 1. Identify all pharmacy / drug store brands in the dataset
--    Result: 59 unique pharmacy brands
-- ------------------------------------------------------------
-- SELECT *
-- FROM `her3-fa25-mgmt58200-final.safegraph.brands`
-- WHERE sub_category = 'Pharmacies and Drug Stores';


-- ------------------------------------------------------------
-- 2. Pharmacy density by county (per 10,000 residents)
--    Ordered ascending to surface underserved counties first
-- ------------------------------------------------------------
-- SELECT
--   cbg_fips.county                                              AS county_name,
--   cbg_fips.state                                              AS state_name,
--   (COUNT(DISTINCT places.safegraph_place_id) * 10000.0
--     / SUM(t0.pop_total))                                       AS pharmacies_per_10k
-- FROM `her3-fa25-mgmt58200-final`.`safegraph`.`places`         AS places
-- INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`visits`   AS visits
--   ON places.safegraph_place_id = visits.safegraph_place_id
-- INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t0
--   ON visits.poi_cbg = t0.cbg
-- INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips` AS cbg_fips
--   ON SUBSTRING(visits.poi_cbg, 1, 5) = cbg_fips.state_fips || cbg_fips.county_fips
-- WHERE
--   LOWER(places.top_category) LIKE '%pharmacies%'
--   OR LOWER(places.sub_category) LIKE '%pharmacies%'
-- GROUP BY cbg_fips.county, cbg_fips.state
-- ORDER BY pharmacies_per_10k ASC;


-- ------------------------------------------------------------
-- 3. Counties with total population below 10,000
--    Useful for understanding rural access gaps
-- ------------------------------------------------------------
-- SELECT
--   cbg_fips.county,
--   cbg_fips.state,
--   SUM(t0.pop_total) AS total_county_population
-- FROM `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t0
-- INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips`   AS cbg_fips
--   ON SUBSTRING(t0.cbg, 1, 5) = cbg_fips.state_fips || cbg_fips.county_fips
-- GROUP BY cbg_fips.county, cbg_fips.state
-- HAVING SUM(t0.pop_total) < 10000
-- ORDER BY cbg_fips.county, cbg_fips.state;


-- ------------------------------------------------------------
-- 4. Lower-income population percentage by county
--    Lower income = households earning < $30k/yr
--    (inc_lt10 + inc_10-15 + inc_15-20 + inc_20-25 + inc_25-30)
-- ------------------------------------------------------------
-- SELECT
--   cbg_fips.county,
--   cbg_fips.state,
--   SUM(
--     t0.inc_lt10 + t0.`inc_10-15` + t0.`inc_15-20`
--     + t0.`inc_20-25` + t0.`inc_25-30`)          AS total_lower_income_population,
--   SUM(t0.inc_total)                              AS total_income_population,
--   (SUM(
--     t0.inc_lt10 + t0.`inc_10-15` + t0.`inc_15-20`
--     + t0.`inc_20-25` + t0.`inc_25-30`) * 100.0
--   / SUM(t0.inc_total))                           AS percentage_lower_income
-- FROM `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t0
-- INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips`   AS cbg_fips
--   ON SUBSTRING(t0.cbg, 1, 5) = CONCAT(cbg_fips.state_fips, cbg_fips.county_fips)
-- GROUP BY cbg_fips.county, cbg_fips.state
-- ORDER BY percentage_lower_income;


-- ------------------------------------------------------------
-- 5. Older population percentage by county (age 60+)
--    Older pop = sum of male + female age bands 60 and above
-- ------------------------------------------------------------
-- SELECT
--   cbg_fips.county,
--   cbg_fips.state,
--   SUM(
--     t0.`pop_m_60-61` + t0.`pop_m_62-64` + t0.`pop_m_65-66` + t0.`pop_m_67-69`
--     + t0.`pop_m_70-74` + t0.`pop_m_75-79` + t0.`pop_m_80-84` + t0.pop_m_gte85
--     + t0.`pop_f_60-61` + t0.`pop_f_62-64` + t0.`pop_f_65-66` + t0.`pop_f_67-69`
--     + t0.`pop_f_70-74` + t0.`pop_f_75-79` + t0.`pop_f_80-84` + t0.pop_f_gte85
--   )                                              AS total_older_population,
--   SUM(t0.pop_total)                              AS total_county_population,
--   (SUM(
--     t0.`pop_m_60-61` + t0.`pop_m_62-64` + t0.`pop_m_65-66` + t0.`pop_m_67-69`
--     + t0.`pop_m_70-74` + t0.`pop_m_75-79` + t0.`pop_m_80-84` + t0.pop_m_gte85
--     + t0.`pop_f_60-61` + t0.`pop_f_62-64` + t0.`pop_f_65-66` + t0.`pop_f_67-69`
--     + t0.`pop_f_70-74` + t0.`pop_f_75-79` + t0.`pop_f_80-84` + t0.pop_f_gte85
--   ) * 100.0 / SUM(t0.pop_total))                AS percentage_older_population
-- FROM `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t0
-- INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips`   AS cbg_fips
--   ON SUBSTRING(t0.cbg, 1, 5) = CONCAT(cbg_fips.state_fips, cbg_fips.county_fips)
-- GROUP BY cbg_fips.county, cbg_fips.state
-- ORDER BY percentage_older_population DESC;


-- ------------------------------------------------------------
-- 6. Correlation: Median household income vs pharmacy density
--    Method: estimate median from income bracket distributions,
--    then compute Pearson correlation via BigQuery CORR()
-- ------------------------------------------------------------
-- WITH
--   PharmacyDensity AS (
--     SELECT
--       cbg_fips.county                                          AS county_name,
--       cbg_fips.state                                          AS state_name,
--       SUM(t0.pop_total)                                       AS total_county_population,
--       COUNT(DISTINCT places.safegraph_place_id)               AS pharmacy_count,
--       (COUNT(DISTINCT places.safegraph_place_id) * 10000.0
--         / SUM(t0.pop_total))                                   AS pharmacies_per_10k_population
--     FROM `her3-fa25-mgmt58200-final`.`safegraph`.`places`     AS places
--     INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`visits` AS visits
--       ON places.safegraph_place_id = visits.safegraph_place_id
--     INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t0
--       ON visits.poi_cbg = t0.cbg
--     INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips` AS cbg_fips
--       ON SUBSTRING(visits.poi_cbg, 1, 5) = CONCAT(cbg_fips.state_fips, cbg_fips.county_fips)
--     WHERE
--       LOWER(places.top_category) LIKE '%pharmacies%'
--       OR LOWER(places.sub_category) LIKE '%pharmacies%'
--     GROUP BY cbg_fips.county, cbg_fips.state
--     HAVING SUM(t0.pop_total) > 0 AND COUNT(DISTINCT places.safegraph_place_id) > 0
--   ),
--   EstimatedMedianIncome AS (
--     SELECT
--       cbg_fips.county                                          AS county_name,
--       cbg_fips.state                                          AS state_name,
--       SUM(
--         t0.inc_lt10 * 5000 + t0.`inc_10-15` * 12500 + t0.`inc_15-20` * 17500
--         + t0.`inc_20-25` * 22500 + t0.`inc_25-30` * 27500 + t0.`inc_30-35` * 32500
--         + t0.`inc_35-40` * 37500 + t0.`inc_40-45` * 42500 + t0.`inc_45-50` * 47500
--         + t0.`inc_50-60` * 55000 + t0.`inc_60-75` * 67500 + t0.`inc_75-100` * 87500
--         + t0.`inc_100-125` * 112500 + t0.`inc_125-150` * 137500
--         + t0.`inc_150-200` * 175000 + t0.inc_gte200 * 200000
--       )                                                        AS total_estimated_income_sum,
--       SUM(t0.inc_total)                                       AS total_income_population
--     FROM `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t0
--     INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips`   AS cbg_fips
--       ON SUBSTRING(t0.cbg, 1, 5) = CONCAT(cbg_fips.state_fips, cbg_fips.county_fips)
--     GROUP BY cbg_fips.county, cbg_fips.state
--     HAVING SUM(t0.inc_total) > 0
--   )
-- SELECT
--   CORR(
--     pd.pharmacies_per_10k_population,
--     emi.total_estimated_income_sum / emi.total_income_population
--   ) AS correlation_coefficient
-- FROM PharmacyDensity AS pd
-- INNER JOIN EstimatedMedianIncome AS emi
--   ON pd.county_name = emi.county_name AND pd.state_name = emi.state_name;


-- ------------------------------------------------------------
-- 7. Average pharmacy density across all U.S. counties
--    (pharmacies per 1,000 residents, national average)
-- ------------------------------------------------------------
-- SELECT
--   AVG(pharmacy_density.pharmacies_per_1000_population) AS average_pharmacies_per_1000_residents
-- FROM (
--   SELECT
--     cbg_fips.county,
--     cbg_fips.state,
--     COUNT(DISTINCT places.safegraph_place_id)          AS pharmacy_count,
--     SUM(t0.pop_total)                                  AS total_county_population,
--     (COUNT(DISTINCT places.safegraph_place_id) * 1000.0
--       / SUM(t0.pop_total))                             AS pharmacies_per_1000_population
--   FROM `her3-fa25-mgmt58200-final`.`safegraph`.`places` AS places
--   INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`visits` AS visits
--     ON places.safegraph_place_id = visits.safegraph_place_id
--   INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t0
--     ON visits.poi_cbg = t0.cbg
--   INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips` AS cbg_fips
--     ON SUBSTRING(visits.poi_cbg, 1, 5) = CONCAT(cbg_fips.state_fips, cbg_fips.county_fips)
--   WHERE
--     LOWER(places.top_category) LIKE '%pharmacies%'
--     OR LOWER(places.sub_category) LIKE '%pharmacies%'
--   GROUP BY cbg_fips.county, cbg_fips.state
--   HAVING SUM(t0.pop_total) > 0 AND COUNT(DISTINCT places.safegraph_place_id) > 0
-- ) AS pharmacy_density;


-- ------------------------------------------------------------
-- 8. Pharmacy distribution and proportion by state
-- ------------------------------------------------------------
-- SELECT
--   cbg_fips.state                                             AS state_name,
--   COUNT(DISTINCT places.safegraph_place_id)                 AS pharmacy_count,
--   SUM(t0.pop_total)                                         AS total_state_population,
--   (COUNT(DISTINCT places.safegraph_place_id) * 100.0
--     / SUM(t0.pop_total))                                     AS pharmacy_proportion
-- FROM `her3-fa25-mgmt58200-final`.`safegraph`.`places`       AS places
-- INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`visits` AS visits
--   ON places.safegraph_place_id = visits.safegraph_place_id
-- INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t0
--   ON visits.poi_cbg = t0.cbg
-- INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips` AS cbg_fips
--   ON SUBSTRING(visits.poi_cbg, 1, 5) = CONCAT(cbg_fips.state_fips, cbg_fips.county_fips)
-- WHERE
--   LOWER(places.top_category) LIKE '%pharmacies%'
--   OR LOWER(places.sub_category) LIKE '%pharmacies%'
-- GROUP BY cbg_fips.state
-- HAVING SUM(t0.pop_total) > 0
-- ORDER BY pharmacy_proportion DESC;


-- ------------------------------------------------------------
-- 9. Healthcare facilities per capita by state (per 1,000)
--    Covers hospitals, clinics, medical offices, and pharmacies
-- ------------------------------------------------------------
-- SELECT
--   cbg_fips.state                                             AS state_name,
--   COUNT(DISTINCT places.safegraph_place_id)                 AS total_healthcare_facilities,
--   SUM(t0.pop_total)                                         AS total_state_population,
--   (COUNT(DISTINCT places.safegraph_place_id) * 1000.0
--     / SUM(t0.pop_total))                                     AS facilities_per_1000_residents
-- FROM `her3-fa25-mgmt58200-final`.`safegraph`.`places`       AS places
-- INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`visits` AS visits
--   ON places.safegraph_place_id = visits.safegraph_place_id
-- INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t0
--   ON visits.poi_cbg = t0.cbg
-- INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips` AS cbg_fips
--   ON SUBSTRING(visits.poi_cbg, 1, 5) = CONCAT(cbg_fips.state_fips, cbg_fips.county_fips)
-- WHERE
--   LOWER(places.top_category) LIKE '%hospital%'
--   OR LOWER(places.top_category) LIKE '%medical%'
--   OR LOWER(places.top_category) LIKE '%clinic%'
--   OR LOWER(places.top_category) LIKE '%healthcare%'
--   OR LOWER(places.top_category) LIKE '%pharmacies%'
--   OR LOWER(places.sub_category) LIKE '%hospital%'
--   OR LOWER(places.sub_category) LIKE '%medical%'
--   OR LOWER(places.sub_category) LIKE '%clinic%'
--   OR LOWER(places.sub_category) LIKE '%healthcare%'
--   OR LOWER(places.sub_category) LIKE '%pharmacies%'
-- GROUP BY cbg_fips.state
-- HAVING SUM(t0.pop_total) > 0
-- ORDER BY facilities_per_1000_residents DESC;


-- ============================================================
-- 10. ACTIVE QUERY: Correlation between older population (60+)
--     and pharmacy density by county
--     Result: Pearson correlation coefficient
-- ============================================================
WITH
  PharmacyDensity AS (
    SELECT
      cbg_fips.county                                          AS county_name,
      cbg_fips.state                                          AS state_name,
      COUNT(DISTINCT places.safegraph_place_id)               AS pharmacy_count,
      SUM(t0.pop_total)                                       AS total_county_population,
      (COUNT(DISTINCT places.safegraph_place_id) * 10000.0
        / SUM(t0.pop_total))                                   AS pharmacies_per_10k_population
    FROM `her3-fa25-mgmt58200-final`.`safegraph`.`places`     AS places
    INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`visits` AS visits
      ON places.safegraph_place_id = visits.safegraph_place_id
    INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t0
      ON visits.poi_cbg = t0.cbg
    INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips` AS cbg_fips
      ON SUBSTRING(t0.cbg, 1, 5) = CONCAT(cbg_fips.state_fips, cbg_fips.county_fips)
    WHERE
      LOWER(places.top_category) LIKE '%pharmacies%'
      OR LOWER(places.sub_category) LIKE '%pharmacies%'
    GROUP BY cbg_fips.county, cbg_fips.state
    HAVING SUM(t0.pop_total) > 0 AND COUNT(DISTINCT places.safegraph_place_id) > 0
  ),
  OlderPopulation AS (
    SELECT
      cbg_fips.county                                          AS county_name,
      cbg_fips.state                                          AS state_name,
      SUM(
        t0.`pop_m_60-61` + t0.`pop_m_62-64` + t0.`pop_m_65-66` + t0.`pop_m_67-69`
        + t0.`pop_m_70-74` + t0.`pop_m_75-79` + t0.`pop_m_80-84` + t0.pop_m_gte85
        + t0.`pop_f_60-61` + t0.`pop_f_62-64` + t0.`pop_f_65-66` + t0.`pop_f_67-69`
        + t0.`pop_f_70-74` + t0.`pop_f_75-79` + t0.`pop_f_80-84` + t0.pop_f_gte85
      )                                                        AS total_older_population,
      SUM(t0.pop_total)                                       AS total_population
    FROM `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_demographics` AS t0
    INNER JOIN `her3-fa25-mgmt58200-final`.`safegraph`.`cbg_fips`   AS cbg_fips
      ON SUBSTRING(t0.cbg, 1, 5) = CONCAT(cbg_fips.state_fips, cbg_fips.county_fips)
    GROUP BY cbg_fips.county, cbg_fips.state
    HAVING SUM(t0.pop_total) > 0
  )
SELECT
  CORR(
    pd.pharmacies_per_10k_population,
    op.total_older_population / op.total_population
  ) AS correlation_coefficient
FROM PharmacyDensity AS pd
INNER JOIN OlderPopulation AS op
  ON pd.county_name = op.county_name AND pd.state_name = op.state_name;
