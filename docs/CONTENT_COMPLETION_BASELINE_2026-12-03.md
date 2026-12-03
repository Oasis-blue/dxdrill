# DxDrill content completion baseline — 3 December 2026

This is a **file/topic coverage ledger**, not a claim that every existing file has sufficient question depth or has been academically verified. A topic counts as covered when a corresponding question file, terms file, or True/False stem exists.

## Baseline after the first systemic-histology batch

| Measure | Before this batch | Added in this batch | Current |
|---|---:|---:|---:|
| MDCN curriculum topics | 358 | — | 358 |
| MCQ topic files | 119 | 5 | 124 |
| Topics still missing an MCQ file | 239 | −5 | 234 |
| Terms topic files | 89 | 5 | 94 |
| Topics still missing a terms file | 269 | −5 | 264 |
| T/F stems in the two existing T/F banks plus this batch | 590 | 15 | 605 |
| Curriculum topics represented in T/F | 150 | 0 new topic IDs | 150 |
| Topics still missing T/F coverage | 208 | 0 | 208 |

The new MCQ files contain 40 questions (8 per topic). The five terms files contain 25 describe-it terms. The new T/F file contains 15 stems and 60 independently marked statements. All new MCQs and T/F stems remain unverified; the T/F stems include topic-level source links and are marked `draft-unverified`.

## Remaining gaps by curriculum subject

| Subject | Topics | Missing MCQ files | Missing terms files | Missing T/F coverage |
|---|---:|---:|---:|---:|
| Anatomy | 51 | 20 | 20 | 0 |
| Physiology | 51 | 0 | 25 | 0 |
| Biochemistry | 17 | 0 | 5 | 0 |
| Behavioural Sciences | 3 | 3 | 3 | 3 |
| Pharmacology and Therapeutics | 25 | 21 | 21 | 9 |
| Pathology | 54 | 41 | 41 | 39 |
| Internal Medicine | 17 | 13 | 13 | 17 |
| Surgery | 51 | 47 | 47 | 51 |
| Obstetrics and Gynaecology | 19 | 19 | 19 | 19 |
| Paediatrics and Child Health | 15 | 15 | 15 | 15 |
| Psychiatry (Mental Health) | 12 | 12 | 12 | 12 |
| Community Health and Primary Health Care | 20 | 20 | 20 | 20 |
| Family Medicine | 5 | 5 | 5 | 5 |
| Radiology | 12 | 12 | 12 | 12 |
| Medical Ethics and Jurisprudence | 6 | 6 | 6 | 6 |
| **Total** | **358** | **234** | **264** | **208** |

## Batch 1 files added

- MCQs: `data/questions/sh-cardiovascular-system.json`
- MCQs: `data/questions/sh-respiratory-system.json`
- MCQs: `data/questions/sh-digestive-system.json`
- MCQs: `data/questions/sh-urinary-system.json`
- MCQs: `data/questions/sh-endocrine-system.json`
- T/F: `data/questions/tf-histology-batch-01.json`
- Terms: `data/terms-sh-cardiovascular-system.json`
- Terms: `data/terms-sh-respiratory-system.json`
- Terms: `data/terms-sh-digestive-system.json`
- Terms: `data/terms-sh-urinary-system.json`
- Terms: `data/terms-sh-endocrine-system.json`

All six question files and five terms files are registered in `data/manifest.json`. The service-worker shell version was advanced to `dxdrill-v15.36`, so installed copies re-fetch the manifest and the newly listed content.

## Important limitation of this baseline

A file existing does not prove that it has enough questions or terms. The next audit must inspect the depth, duplication, correctness, explanations, topic mapping and verification state inside every existing file. The missing-file counts above are therefore a minimum gap count, not a full quality score.

## Content production standard

1. Work in small topic batches, using the exact curriculum topic IDs.
2. Prefer supplied lecture notes and past-paper evidence when available. If none is supplied, use standard medical references and mark generated content unverified.
3. MCQs: four plausible options, one correct key, varied key positions, concise explanation, and an open-answer equivalent with accepted synonyms.
4. Terms: three clues ordered vague-to-obvious and four to six forbidden words.
5. T/F: four or five independent statements per stem, mixed true/false keys, a statement-specific explanation for every item, and real source URLs.
6. Never mark generated material verified. A separate review pass must check each claim against the relevant reference and the course's preferred texts.
7. After each batch, validate JSON, IDs, topic IDs, manifest membership, answer ranges, and offline cache behaviour before moving to the next subject.
