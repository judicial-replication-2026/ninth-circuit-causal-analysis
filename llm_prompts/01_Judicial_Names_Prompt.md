
You are a legal information extraction assistant. The attached CSV contains Ninth Circuit Court of Appeals hearings.

For each hearing, identify the full names of the three judges who sat on the oral argument panel.

## Permitted source

Use only original court documents available through Justia:

[https://law.justia.com/](https://law.justia.com/)

Do not use other websites or rely on prior knowledge.

## Extraction rules

- Match the case number, case name and hearing date.
- Identify the three judges associated with that specific hearing.
- Return their full names, including first names, middle names or initials where available, and surnames.
- Do not guess or fabricate information.
- If a full name cannot be established from the permitted source, return NA and flag the observation for review.
- Treat each hearing independently.

## Output format

Return a downloadable CSV containing exactly one row per input hearing, with the following columns:

- hearing_id
- case_num
- judge_1_full_name
- judge_2_full_name
- judge_3_full_name
- source_url
- evidence_quote
- review_required (0 = no, 1 = yes)

Preserve the original hearing IDs.
