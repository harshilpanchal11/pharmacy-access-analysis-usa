-- ============================================================
-- 01 | Initial Data Exploration
-- Dataset: SafeGraph (BigQuery)
-- Purpose: Familiarise with the tables and spot key brands
-- ============================================================

-- Preview brand names available in the dataset
SELECT brand_name
FROM `her3-fa25-mgmt58200-final.safegraph.brands`
LIMIT 1000;

-- Locate "Best Value" pharmacy brand entries
SELECT *
FROM `her3-fa25-mgmt58200-final.safegraph.brands`
WHERE brand_name LIKE 'Best Value%';

-- Sample distinct addresses for a specific brand (Best Value: SG_BRAND_57671a22de5753d1)
SELECT DISTINCT street_address
FROM `her3-fa25-mgmt58200-final.safegraph.visits`
WHERE safegraph_brand_ids = 'SG_BRAND_57671a22de5753d1';
