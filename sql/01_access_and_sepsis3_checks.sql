--01_access_and_sepsis3_checks.sql
--Purpose: Confirm BigQuery access to MIMIC-IV v3.1 and verify the structure
--          of the mimic-code derived sepsis3 table.
--Environment: Google BigQuery, physionet-data
--Date: 2026-12-24
--Results (aggregate only) recorded in docs/data_verification_log.md

--check 1: Total ICU stays (expected: 94,458 for MIMIC-IV v3.1)
SELECT COUNT(*) AS n_icu_stays
FROM `physionet-data.mimiciv_3_1_icu.icustays`;

--check 2: Rows in the derived Sepsis-3 table
SELECT COUNT(*) AS n_sepsis3_stays
FROM `physionet-data.mimiciv_3_1_derived.sepsis3`;

--check 3: Is it one row per ICU stay, and do all rows meet Sepsis-3?
--result: n_rows = n_icu_stays = n_sepsis3_true = 32,899
SELECT
  COUNT(*)                AS n_rows,
  COUNT(DISTINCT stay_id) AS n_icu_stays,
  COUNTIF(sepsis3)        AS n_sepsis3_true
FROM `physionet-data.mimiciv_3_1_derived.sepsis3`;