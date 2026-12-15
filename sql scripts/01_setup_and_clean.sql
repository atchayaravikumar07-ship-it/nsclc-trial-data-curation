-- NSCLC clinical trial landscape: setup and cleaning
-- Atchaya Ravikumar, December 2026
-- Source: ClinicalTrials.gov, non-small cell lung cancer, interventional studies, downloaded 2,710 studies as CSV
-- Database: nsclc_trials (PostgreSQL 18, run in pgAdmin)


-- 1. Raw table
-- Every column is text on purpose, so the import never changes a value.
-- Load NSCLC_raw.csv with pgAdmin: right-click the table > Import/Export Data
-- (csv, header on, comma, quote ", escape ", UTF8).

CREATE TABLE raw_studies (
    nct_number                text,
    study_title               text,
    study_url                 text,
    study_status              text,
    conditions                text,
    interventions             text,
    primary_outcome_measures  text,
    sponsor                   text,
    collaborators             text,
    phases                    text,
    enrollment                text,
    study_type                text,
    start_date                text,
    primary_completion_date   text,
    locations                 text
);

-- Row count should match the download (2,710) and every NCT number should be unique.
SELECT COUNT(*) FROM raw_studies;
SELECT COUNT(DISTINCT nct_number) FROM raw_studies;
SELECT * FROM raw_studies LIMIT 5;


-- 2. Look at the raw data before cleaning anything
SELECT study_status, COUNT(*) FROM raw_studies GROUP BY 1 ORDER BY 2 DESC;
SELECT phases, COUNT(*) FROM raw_studies GROUP BY 1 ORDER BY 2 DESC;
SELECT study_type, COUNT(*) FROM raw_studies GROUP BY 1;

-- Missing values (both came back 0)
SELECT COUNT(*) FROM raw_studies WHERE start_date IS NULL OR TRIM(start_date) = '';
SELECT COUNT(*) FROM raw_studies WHERE enrollment IS NULL OR TRIM(enrollment) = '';


-- 3. Clean copy
-- raw_studies is never edited. All fixes go into clean_studies, so I can always compare.
-- has_india_site: ", India" must be a whole word at the end of a site entry,
-- so the US state of Indiana and places like Indianapolis are not counted.

CREATE TABLE clean_studies AS
SELECT
    TRIM(nct_number)                          AS nct_number,
    TRIM(study_title)                         AS study_title,
    study_url,
    TRIM(study_status)                        AS study_status,
    conditions,
    interventions,
    primary_outcome_measures,
    TRIM(sponsor)                             AS sponsor,
    collaborators,
    NULLIF(TRIM(phases), '')                  AS phases,
    CASE WHEN TRIM(enrollment) ~ '^[0-9]+$'
         THEN TRIM(enrollment)::int END       AS enrollment,
    study_type,
    NULLIF(TRIM(start_date), '')              AS start_date,
    CASE WHEN TRIM(start_date) ~ '^[0-9]{4}'
         THEN LEFT(TRIM(start_date), 4)::int END AS start_year,
    primary_completion_date,
    locations,
    (locations ~* ', India\s*(\||$)')         AS has_india_site
FROM raw_studies;

SELECT COUNT(*) FROM clean_studies;   -- 2,710


-- 4. Readable phase labels
-- The raw codes (PHASE1|PHASE2 and so on) are hard to read in charts.
ALTER TABLE clean_studies ADD COLUMN phase_group text;

UPDATE clean_studies SET phase_group = CASE
    WHEN phases IS NULL            THEN 'Not stated'
    WHEN phases = 'NA'             THEN 'Not applicable'
    WHEN phases = 'EARLY_PHASE1'   THEN 'Early Phase 1'
    WHEN phases = 'PHASE1'         THEN 'Phase 1'
    WHEN phases = 'PHASE1|PHASE2'  THEN 'Phase 1/2'
    WHEN phases = 'PHASE2'         THEN 'Phase 2'
    WHEN phases = 'PHASE2|PHASE3'  THEN 'Phase 2/3'
    WHEN phases = 'PHASE3'         THEN 'Phase 3'
    WHEN phases = 'PHASE4'         THEN 'Phase 4'
    ELSE phases
END;

SELECT phase_group, COUNT(*) FROM clean_studies GROUP BY 1 ORDER BY 2 DESC;   -- adds up to 2,710
SELECT start_year, COUNT(*) FROM clean_studies GROUP BY 1 ORDER BY 1;


-- 5. Check the India flag
-- A strict count on the raw table should give the same number as the flag (46).
SELECT COUNT(*) FROM raw_studies WHERE locations ~* ', India([^a-z]|$)';
SELECT COUNT(*) FROM clean_studies WHERE has_india_site;


-- 6. Sponsors
-- Top 30 first, then a search for big companies that might be spelled more than one way.
SELECT sponsor, COUNT(*) AS trials
FROM clean_studies
GROUP BY sponsor
ORDER BY trials DESC
LIMIT 30;

SELECT sponsor, COUNT(*) AS trials
FROM clean_studies
WHERE sponsor ILIKE '%astrazeneca%'
   OR sponsor ILIKE '%pfizer%'
   OR sponsor ILIKE '%merck%'
   OR sponsor ILIKE '%roche%'
   OR sponsor ILIKE '%genentech%'
   OR sponsor ILIKE '%novartis%'
   OR sponsor ILIKE '%lilly%'
   OR sponsor ILIKE '%bristol%'
   OR sponsor ILIKE '%abbvie%'
   OR sponsor ILIKE '%amgen%'
GROUP BY sponsor
ORDER BY sponsor;

-- Genentech belongs to Roche and Seagen to Pfizer, so I group them under the parent.
-- University of Rochester only showed up because its name contains "roche", so it is left alone.
ALTER TABLE clean_studies ADD COLUMN sponsor_group text;

UPDATE clean_studies
SET sponsor_group = CASE
    WHEN sponsor IN ('Hoffmann-La Roche', 'Genentech, Inc.') THEN 'Roche (incl. Genentech)'
    WHEN sponsor = 'Pfizer' OR sponsor ILIKE 'Seagen%' THEN 'Pfizer (incl. Seagen)'
    ELSE sponsor
END;

SELECT sponsor_group, COUNT(*) AS trials
FROM clean_studies
WHERE sponsor_group LIKE 'Roche%' OR sponsor_group LIKE 'Pfizer%'
GROUP BY sponsor_group;   -- Roche 19, Pfizer 45
