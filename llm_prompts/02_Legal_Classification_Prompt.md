## Task

You are a legal information extraction assistant. For each Ninth Circuit hearing in the attached CSV, identify its publication outcome, case type and case origin.

## Permitted source

Use only original court documents available through Justia:

[https://law.justia.com/](https://law.justia.com/)

Do not use other websites or rely on prior knowledge.

## Extraction rules

Match the case number and hearing date. Decisions may be issued in subsequent years.

**Precedent:** 1 = published opinion; 0 = unpublished memorandum; NA = unresolved. Do not infer non-publication from a missing opinion.

**Case type:** Agency, Bankruptcy, Civil, Criminal, Habeas, Original proceeding, Prisoner, Prisoner death penalty or Tax Court.

**Case origin:** Identify the specific originating court, tribunal or administrative agency.

Provide direct source URLs and short documentary quotations supporting the classifications in a single evidence column.

Do not guess. Return NA for uncertain variables and retain successfully extracted information. Flag missing, conflicting or uncertain classifications for manual review.

## Output format

Return a downloadable CSV containing exactly one row per input hearing and the following columns:

- hearing_id
- case_num
- precedent
- disposition_type
- decision_date
- case_type
- case_origin
- source_url
- evidence_quote
- review_required (0 = no, 1 = yes)

Preserve all original hearing IDs and case numbers. Do not omit unresolved observations.

Save the output using the original input filename with `_Outcome` appended before .csv.
