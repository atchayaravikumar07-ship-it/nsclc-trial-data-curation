-- NSCLC clinical trial landscape: hand curation check and summary queries
-- Atchaya Ravikumar, December 2026
-- Run 01_setup_and_clean.sql first.


-- 1. Curation sample
-- 40 random trials. Run this only once: random() gives a different sample each time,
-- and my hand labels belong to this exact set.
CREATE TABLE curation_sample AS
SELECT nct_number, study_title, interventions, primary_outcome_measures, study_url
FROM clean_studies
ORDER BY random()
LIMIT 40;

SELECT COUNT(*) FROM curation_sample;   -- 40

-- I exported this table to CSV, filled drug_type, endpoint_category and biomarker by hand in Excel,
-- saved curation_sample_filled.csv and loaded it into the table below.
CREATE TABLE curation_labels (
    nct_number                text,
    study_title               text,
    interventions             text,
    primary_outcome_measures  text,
    study_url                 text,
    drug_type                 text,
    endpoint_category         text,
    biomarker                 text
);

SELECT COUNT(*) FROM curation_labels;   -- 40
SELECT drug_type, COUNT(*) FROM curation_labels GROUP BY drug_type ORDER BY 2 DESC;
SELECT endpoint_category, COUNT(*) FROM curation_labels GROUP BY endpoint_category ORDER BY 2 DESC;
SELECT biomarker, COUNT(*) FROM curation_labels GROUP BY biomarker ORDER BY 2 DESC;


-- 2. Simple keyword rules, to compare with my hand labels
-- Drug type: radiation or procedure first, then two or more interventions as "Combination",
-- then a short list of known drug names.
-- Endpoint: read only the first primary outcome.
-- Biomarker: look for EGFR, ALK, KRAS or PD-L1 in the title.
CREATE TABLE rule_check AS
SELECT
  nct_number,
  drug_type,
  endpoint_category,
  biomarker,
  CASE
    WHEN interventions ILIKE '%RADIATION:%' OR interventions ILIKE '%PROCEDURE:%' THEN 'Radiation or procedure'
    WHEN array_length(string_to_array(interventions, '|'), 1) >= 2 THEN 'Combination'
    WHEN interventions ~* 'cisplatin|carboplatin|pemetrexed|docetaxel|paclitaxel|gemcitabine' THEN 'Chemotherapy'
    WHEN interventions ~* 'pembrolizumab|nivolumab|atezolizumab|durvalumab|cemiplimab|sugemalimab' THEN 'Immunotherapy'
    WHEN interventions ~* 'osimertinib|erlotinib|gefitinib|brigatinib|sotorasib|furmonertinib|anlotinib' THEN 'Targeted therapy'
    ELSE 'Other'
  END AS drug_rule,
  CASE
    WHEN split_part(primary_outcome_measures, '|', 1) ILIKE '%overall survival%'
      OR split_part(primary_outcome_measures, '|', 1) ILIKE 'OS,%' THEN 'OS'
    WHEN split_part(primary_outcome_measures, '|', 1) ILIKE '%progression%'
      OR split_part(primary_outcome_measures, '|', 1) ILIKE 'PFS%' THEN 'PFS'
    WHEN split_part(primary_outcome_measures, '|', 1) ILIKE '%objective response%'
      OR split_part(primary_outcome_measures, '|', 1) ILIKE '%(ORR)%'
      OR split_part(primary_outcome_measures, '|', 1) ILIKE 'ORR%' THEN 'ORR'
    ELSE 'Other'
  END AS endpoint_rule,
  CASE
    WHEN study_title ILIKE '%EGFR%' THEN 'EGFR'
    WHEN study_title ~* '\yALK\y' THEN 'ALK'
    WHEN study_title ILIKE '%KRAS%' THEN 'KRAS'
    WHEN study_title ILIKE '%PD-L1%' THEN 'PD-L1'
    ELSE 'None mentioned'
  END AS biomarker_rule
FROM curation_labels;

-- How often the rules agree with my labels (out of 40)
SELECT 'drug_type' AS field,
       COUNT(*) FILTER (WHERE drug_type = drug_rule) AS matches,
       COUNT(*) AS total
FROM rule_check
UNION ALL
SELECT 'endpoint',
       COUNT(*) FILTER (WHERE endpoint_category = endpoint_rule),
       COUNT(*)
FROM rule_check
UNION ALL
SELECT 'biomarker',
       COUNT(*) FILTER (WHERE biomarker = biomarker_rule),
       COUNT(*)
FROM rule_check;

-- Where they disagree
SELECT nct_number, drug_type, drug_rule FROM rule_check WHERE drug_type <> drug_rule;
SELECT nct_number, endpoint_category, endpoint_rule FROM rule_check WHERE endpoint_category <> endpoint_rule;
SELECT nct_number, biomarker, biomarker_rule FROM rule_check WHERE biomarker <> biomarker_rule;


-- 3. Summary queries for the findings
-- Each result was saved as a CSV in the outputs folder and charted in Excel.

-- Trials by phase
SELECT phase_group, COUNT(*) AS trials
FROM clean_studies
GROUP BY phase_group
ORDER BY trials DESC;

-- Trials by status
SELECT study_status, COUNT(*) AS trials
FROM clean_studies
GROUP BY study_status
ORDER BY trials DESC;

-- Trials by start year (24 have an anticipated 2027 start)
SELECT start_year, COUNT(*) AS trials
FROM clean_studies
GROUP BY start_year
ORDER BY start_year;

-- Top 10 sponsors, using the grouped names
SELECT sponsor_group, COUNT(*) AS trials
FROM clean_studies
GROUP BY sponsor_group
ORDER BY trials DESC
LIMIT 10;

-- Trials with a site in India, by phase (46 in total)
SELECT phase_group, COUNT(*) AS trials
FROM clean_studies
WHERE has_india_site
GROUP BY phase_group
ORDER BY trials DESC;
