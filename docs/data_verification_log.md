# Data Verification Log

Records questions raised about the data, how each was checked, and what was found.
Purpose: no assumption about MIMIC-IV structure or definitions is used in the analysis
without being verified against source code, official documentation, or an aggregate test.

Data source: MIMIC-IV v3.1 via Google BigQuery (`physionet-data`)
Only aggregate results are recorded here — no patient-level data.

---

## Entry 1 — Access check
**Date:** 2026-12-23
**Question:** Is BigQuery access to MIMIC-IV v3.1 working, and is it the correct version?
**Method:** Aggregate query (saved in `sql/01_access_and_sepsis3_checks.sql`):
`SELECT COUNT(*) FROM physionet-data.mimiciv_3_1_icu.icustays`
**Result:** 94,458 ICU stays — matches the documented count for MIMIC-IV v3.1.
**Conclusion:** Access confirmed; correct version.

---

## Entry 2 — What does the derived `sepsis3` table contain?
**Date:** 2026-12-24 (aggregate test); 2026-12-30 (source code review)

**Question:** Does every row in `mimiciv_3_1_derived.sepsis3` represent a patient meeting
Sepsis-3, or are rows ICU stays with *suspected* infection, with a separate flag for
meeting full Sepsis-3 criteria (suspected infection + SOFA ≥ 2)?

**Why it matters:** This table defines the base population (Protocol Section 3,
Component 1). Using it without the correct filter could include patients who do not
meet Sepsis-3.

**Methods used to verify:**

1. **Aggregate test query** (saved in `sql/01_access_and_sepsis3_checks.sql`):
   `SELECT COUNT(*), COUNT(DISTINCT stay_id), COUNTIF(sepsis3) FROM physionet-data.mimiciv_3_1_derived.sepsis3`

   | Total rows | Distinct ICU stays | sepsis3 = TRUE |
   |---|---|---|
   | 32,899 | 32,899 | 32,899 |

2. **Source code check:** I read `mimic-iv/concepts/sepsis/sepsis3.sql` in the
   MIT-LCP mimic-code GitHub repository (accessed 2026-12-30). The script:
   1. Keeps only SOFA periods with a score of 2 or more (`WHERE sofa_24hours >= 2`).
   2. Links these to suspected infection events (antibiotic + culture) using an
      INNER JOIN, only if the SOFA period falls between 48 hours before and
      24 hours after the suspected infection.
   3. Defines `sepsis3` as SOFA >= 2 AND suspected infection. Because steps 1 and 2
      already guarantee both, this is always TRUE.
   4. Keeps only the earliest Sepsis-3 moment per ICU stay (`WHERE rn_sus = 1`).

   This explains the test result: every row is Sepsis-3, and each ICU stay appears once.

3. **Not needed:** Schema tab and documentation checks — the question is already
   answered by the source code and the aggregate test.

**Conclusion:**
- Each ICU stay appears only once.
- Every row already meets Sepsis-3, so no extra filter is needed.
- The initial assumption (that the table might include suspected-infection-only rows)
  was tested and found to be incorrect.

**Limitations noted from the code:**
- Sepsis-3 onset is only defined inside the ICU; sepsis that began before ICU
  admission (e.g., in the emergency department) may be assigned a later onset time.
- Baseline SOFA is assumed to be 0 (no pre-existing organ dysfunction is accounted for).

**Effect on analysis:** Base population = 32,899 Sepsis-3 ICU stays (first box of the
cohort flow diagram). The cohort query uses this table directly, with no extra filter.
The two limitations above will be added to Protocol Section 6 (Anticipated limitations).