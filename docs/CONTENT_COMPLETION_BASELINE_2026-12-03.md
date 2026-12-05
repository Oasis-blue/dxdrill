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


## Batch 2 — systemic embryology and radiological anatomy

Added a second Anatomy batch:

- Five MCQ topic files, eight questions each (40 MCQs).
- Five terminology files, five describe-it terms each (25 terms).
- No additional T/F stems were necessary for these five topics because all five already had T/F coverage in the existing bank.

New topic IDs:
- `se-musculoskeletal-system-and-ossification`
- `se-digestive-system`
- `se-genitourinary-system`
- `se-nervous-system-and-endocrine-glands`
- `ra-musculoskeletal-system`

### Current coverage after batch 2

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 129 |
| Topics still missing an MCQ file | 229 |
| Terms topic files | 99 |
| Topics still missing a terms file | 259 |
| T/F stems in the two existing T/F banks plus batch 1 | 605 |
| Curriculum topics represented in T/F | 150 |
| Topics still missing T/F coverage | 208 |
| MCQ files listed in manifest | 149 |
| Terms files listed in manifest | 108 |

### Current remaining gaps by subject

| Subject | Topics | Missing MCQ files | Missing terms files | Missing T/F coverage |
|---|---:|---:|---:|---:|
| Anatomy | 51 | 15 | 15 | 0 |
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
| **Total** | **358** | **229** | **259** | **208** |

These are still missing-file/topic counts, not a measure of how complete or correct existing banks are. A separate depth and quality audit remains necessary.


## Batch 3 — cardiovascular and gastrointestinal physiology terminology

Added five missing Physiology terminology files:

- `pb-platelets-and-haemostasis`
- `pb-blood-groups`
- `pi-motor-functions-of-the-gi-tract`
- `pi-digestion-and-absorption`
- `pi-accessory-organs`

This batch adds 25 terms. The associated MCQ and T/F banks already existed, so those were not duplicated.

### Current topic-file coverage after batch 3

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 129 |
| Topics still missing an MCQ file | 229 |
| Terms topic files | 104 |
| Topics still missing a terms file | 254 |
| T/F stems in the two existing T/F banks plus batch 1 | 605 |
| Curriculum topics represented in T/F | 150 |
| Topics still missing T/F coverage | 208 |
| MCQ files listed in manifest | 149 |
| Terms files listed in manifest | 113 |

The missing-term count is now 254: 20 Physiology topics remain without terminology files, alongside the remaining gaps in the other subjects. Existing file depth and academic correctness still need their own audit.


## Batch 4 — renal physiology terminology

Added five more missing Physiology terminology files:

- `phys-renal-structure`
- `phys-urine-formation`
- `phys-urine-concentration`
- `phys-renal-acidbase`
- `phys-renal-tests-failure`

This batch adds 25 terms. The corresponding MCQ and T/F topic banks were already present.

### Current coverage after batch 4

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 129 |
| Topics still missing an MCQ file | 229 |
| Terms topic files | 109 |
| Topics still missing a terms file | 249 |
| T/F stems in the two existing T/F banks plus batch 1 | 605 |
| Curriculum topics represented in T/F | 150 |
| Topics still missing T/F coverage | 208 |
| MCQ files listed in manifest | 149 |
| Terms files listed in manifest | 118 |

Physiology now has 15 remaining topics without terms files. These are not all of the Physiology gaps: the remaining 249 term-file gaps across the curriculum still need to be filled and reviewed.


## Batch 5 — physiology terminology: nutrition, micturition, renal endocrine and skin

Added five missing Physiology terminology files:

- `pi-diets-bmr-and-malnutrition`
- `phys-micturition`
- `phys-dialysis-diuretics`
- `phys-renal-endocrine`
- `phys-skin`

This batch adds 25 terms. The associated MCQ and T/F topic banks already existed.

### Current coverage after batch 5

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 129 |
| Topics still missing an MCQ file | 229 |
| Terms topic files | 114 |
| Topics still missing a terms file | 244 |
| T/F stems in the two existing T/F banks plus batch 1 | 605 |
| Curriculum topics represented in T/F | 150 |
| Topics still missing T/F coverage | 208 |
| MCQ files listed in manifest | 149 |
| Terms files listed in manifest | 123 |

Ten Physiology topics still lack terms files. The remaining Physiology terminology gaps are concentrated in temperature regulation and endocrine/reproductive physiology.


## Batch 6 — temperature and endocrine physiology terminology

Added 25 terms across five more topics:

- `phys-temperature`
- `pe-hypothalamus-and-pituitary`
- `pe-adrenal-glands`
- `pe-pancreas`
- `pe-gonadal-hormones`

## Batch 7 — other hormones and reproductive physiology terminology

Added 25 terms across the final five missing Physiology topics:

- `pe-other-hormones`
- `pp-male-reproductive-system`
- `pp-female-reproductive-system-and-ovarian-cycle`
- `pp-pregnancy-and-parturition`
- `pp-contraception`

**All 51 Physiology curriculum topics now have a corresponding terms file.** This means file-level terminology coverage is complete for Physiology; content depth and correctness still require review.

### Current coverage after batch 7

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 129 |
| Topics still missing an MCQ file | 229 |
| Terms topic files | 124 |
| Topics still missing a terms file | 234 |
| T/F stems in the two existing T/F banks plus batch 1 | 605 |
| Curriculum topics represented in T/F | 150 |
| Topics still missing T/F coverage | 208 |
| MCQ files listed in manifest | 149 |
| Terms files listed in manifest | 133 |

The next highest-value content work is to complete the five missing Biochemistry terminology files, then fill the three Behavioural Sciences topics across MCQ, terms and T/F before moving into the much larger Pathology, Pharmacology, Medicine and Surgery gaps.


## Batch 8 — Biochemistry terminology completion

Added 25 terms across the five Biochemistry topics that lacked terminology files:

- `bc-chemistry-of-biomolecules`
- `bc-amino-acids-and-proteins`
- `bc-nucleotides-and-nucleic-acids`
- `bc-enzymes-and-bioenergetics`
- `bc-vitamins-and-coenzymes`

**All 17 Biochemistry curriculum topics now have a corresponding terms file.** As with Physiology, this is file-level coverage; the terms still require academic review.

### Current coverage after batch 8

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 129 |
| Topics still missing an MCQ file | 229 |
| Terms topic files | 129 |
| Topics still missing a terms file | 229 |
| T/F stems in the two existing T/F banks plus batch 1 | 605 |
| Curriculum topics represented in T/F | 150 |
| Topics still missing T/F coverage | 208 |
| MCQ files listed in manifest | 149 |
| Terms files listed in manifest | 138 |

The remaining topic-file gaps are now concentrated outside the first three core subjects. The next batch targets the three Behavioural Sciences topics across all three content types.


## Batch 9 — Behavioural Sciences content completion

The three Behavioural Sciences topics were missing all three content types. Added:

- 24 MCQs (8 per topic), with balanced answer-key positions and open-answer synonyms.
- 15 terminology prompts (5 per topic).
- 9 source-linked T/F stems containing 36 independently marked statements.

Topics completed at file level:
- `bh-medical-psychology`
- `bh-medical-sociology`
- `bh-statistics-for-medicine`

All generated MCQs and T/F stems remain unverified. The T/F bank includes WHO sources for mental health and social determinants, and CDC/BMJ references for epidemiology and statistics.

### Current coverage after batch 9

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 132 |
| Topics still missing an MCQ file | 226 |
| Terms topic files | 132 |
| Topics still missing a terms file | 226 |
| T/F stems in the two original banks plus batch 1 and batch 9 | 614 |
| Curriculum topics represented in T/F | 153 |
| Topics still missing T/F coverage | 205 |
| MCQ files listed in manifest | 153 |
| Terms files listed in manifest | 141 |

### Remaining gaps by subject after batch 9

| Subject | Missing MCQ files | Missing terms files | Missing T/F coverage |
|---|---:|---:|---:|
| Anatomy | 15 | 15 | 0 |
| Physiology | 0 | 0 | 0 |
| Biochemistry | 0 | 0 | 0 |
| Behavioural Sciences | 0 | 0 | 0 |
| Pharmacology and Therapeutics | 21 | 21 | 9 |
| Pathology | 41 | 41 | 39 |
| Internal Medicine | 13 | 13 | 17 |
| Surgery | 47 | 47 | 51 |
| Obstetrics and Gynaecology | 19 | 19 | 19 |
| Paediatrics and Child Health | 15 | 15 | 15 |
| Psychiatry (Mental Health) | 12 | 12 | 12 |
| Community Health and Primary Health Care | 20 | 20 | 20 |
| Family Medicine | 5 | 5 | 5 |
| Radiology | 12 | 12 | 12 |
| Medical Ethics and Jurisprudence | 6 | 6 | 6 |
| **Total** | **226** | **226** | **205** |

This is a file/topic inventory only. Existing banks still need a separate question-depth, duplication, explanation and answer-key audit.


## Batch 10 — first Pharmacology content batch

Added the first five Pharmacology topic banks:

- 40 MCQs across cholinergic agonists/antagonists, adrenergic drugs, autacoids, alimentary drugs and respiratory drugs.
- 25 terminology prompts across the same five topics.
- 6 source-linked T/F stems (24 statements) for the two topics that previously lacked T/F coverage: autacoids and alimentary-system drugs.

All MCQs have balanced answer-key positions and open-answer synonyms. New material remains unverified.

### Current coverage after batch 10

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 137 |
| Topics still missing an MCQ file | 221 |
| Terms topic files | 137 |
| Topics still missing a terms file | 221 |
| T/F stems in the banks | 620 |
| Curriculum topics represented in T/F | 155 |
| Topics still missing T/F coverage | 203 |
| MCQ files listed in manifest | 159 |
| Terms files listed in manifest | 146 |

Pharmacology now has 16 remaining MCQ/terms topic gaps and 7 remaining T/F gaps.


## Batch 11 — second Pharmacology content batch

Added five systemic Pharmacology topics:

- 40 MCQs and 25 terminology prompts across blood/coagulation drugs, cardiovascular drugs, diuretics, antibacterial drugs, and antifungal/antiviral/antiprotozoal drugs.
- No additional T/F stems were needed because these five topics already had T/F coverage.

## Batch 12 — third Pharmacology content batch

Added another five Pharmacology topics:

- 40 MCQs and 25 terminology prompts across antimalarial/anthelmintic drugs, cancer chemotherapy, anaesthetics/neuromuscular blockers, anticonvulsants/Parkinsonism drugs, and antipsychotic/antidepressant/anxiolytic drugs.
- 9 source-linked T/F stems (36 statements) for the three topics that previously lacked T/F coverage: chemotherapy, anaesthetics, and psychotropic medicines.

All new MCQs have balanced answer-key positions and accepted open-answer synonyms. Generated content remains unverified.

### Current coverage after batch 12

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 147 |
| Topics still missing an MCQ file | 211 |
| Terms topic files | 147 |
| Topics still missing a terms file | 211 |
| T/F stems in the banks | 629 |
| Curriculum topics represented in T/F | 158 |
| Topics still missing T/F coverage | 200 |
| MCQ files listed in manifest | 170 |
| Terms files listed in manifest | 156 |

Pharmacology now has 6 remaining MCQ/terms topic gaps and 4 remaining T/F gaps. The final Pharmacology batch should close those file-level gaps.


## Batch 13 — final Pharmacology content batch

Added the six remaining Pharmacology topics:

- 48 MCQs (8 per topic).
- 30 terminology prompts (5 per topic).
- 12 source-linked T/F stems (48 statements) for the four topics that previously lacked T/F coverage: analgesics/NSAIDs, obstetric and gynaecological drugs, dermatological drugs, and pharmacoepidemiology/pharmacoeconomics.

**All 25 Pharmacology and Therapeutics topics now have MCQ, terminology and T/F topic-file coverage.** The new MCQs have balanced answer positions and accepted open-answer synonyms. Generated content remains unverified.

### Current coverage after batch 13

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 153 |
| Topics still missing an MCQ file | 205 |
| Terms topic files | 153 |
| Topics still missing a terms file | 205 |
| T/F stems in the banks | 641 |
| Curriculum topics represented in T/F | 162 |
| Topics still missing T/F coverage | 196 |
| MCQ files listed in manifest | 177 |
| Terms files listed in manifest | 162 |

### Remaining gaps by subject after batch 13

| Subject | Missing MCQ files | Missing terms files | Missing T/F coverage |
|---|---:|---:|---:|
| Anatomy | 15 | 15 | 0 |
| Physiology | 0 | 0 | 0 |
| Biochemistry | 0 | 0 | 0 |
| Behavioural Sciences | 0 | 0 | 0 |
| Pharmacology and Therapeutics | 0 | 0 | 0 |
| Pathology | 41 | 41 | 39 |
| Internal Medicine | 13 | 13 | 17 |
| Surgery | 47 | 47 | 51 |
| Obstetrics and Gynaecology | 19 | 19 | 19 |
| Paediatrics and Child Health | 15 | 15 | 15 |
| Psychiatry (Mental Health) | 12 | 12 | 12 |
| Community Health and Primary Health Care | 20 | 20 | 20 |
| Family Medicine | 5 | 5 | 5 |
| Radiology | 12 | 12 | 12 |
| Medical Ethics and Jurisprudence | 6 | 6 | 6 |
| **Total** | **205** | **205** | **196** |

At this point, Anatomy, Physiology, Biochemistry, Behavioural Sciences and Pharmacology have no missing topic files for their applicable content types. The remaining file-coverage work is concentrated in Pathology, the clinical specialties, Community/Family Medicine, Radiology and Medical Ethics.


## Batch 14 — first Pathology content batch

Added five high-yield systemic Pathology topics:

- 40 MCQs across cardiovascular, central nervous system, alimentary/hepatobiliary, endocrine and respiratory pathology.
- 25 terminology prompts across the same five topics.
- No additional T/F stems were needed because these five topics already had T/F coverage.

The MCQs have balanced answer-key positions and accepted open-answer synonyms. The terminology clues were checked for answer leakage. All generated questions remain unverified.

### Current coverage after batch 14

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 158 |
| Topics still missing an MCQ file | 200 |
| Terms topic files | 158 |
| Topics still missing a terms file | 200 |
| T/F stems in the banks | 641 |
| Curriculum topics represented in T/F | 162 |
| Topics still missing T/F coverage | 196 |
| MCQ files listed in manifest | 182 |
| Terms files listed in manifest | 167 |

Pathology now has 36 remaining MCQ/terms topic gaps and 39 remaining T/F gaps.


## Batch 15 — second Pathology content batch

Added five further systemic Pathology topics:

- 40 MCQs and 25 terminology prompts across reproductive organs, musculoskeletal system, skin, urinary system and lymphoreticular system.
- 12 source-linked T/F stems (48 statements) for the four topics that previously lacked T/F coverage: reproductive organs, musculoskeletal system, skin and lymphoreticular system.

The urinary-system topic already had T/F coverage, so it was not duplicated. MCQ answer positions are balanced; terminology clues were checked for answer leakage. All generated material remains unverified.

### Current coverage after batch 15

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 163 |
| Topics still missing an MCQ file | 195 |
| Terms topic files | 163 |
| Topics still missing a terms file | 195 |
| T/F stems in the banks | 653 |
| Curriculum topics represented in T/F | 166 |
| Topics still missing T/F coverage | 192 |
| MCQ files listed in manifest | 188 |
| Terms files listed in manifest | 172 |

Pathology now has 31 remaining MCQ/terms topic gaps and 35 remaining T/F gaps.


## Batch 16 — third Pathology content batch

Added five more Pathology topics:

- 40 MCQs and 25 terminology prompts across head and neck pathology, urinalysis/CSF examination, fluid-electrolyte and acid-base disorders, glucose homeostasis/diabetes, and proteins/enzymes/lipids in diagnosis.
- 12 source-linked T/F stems (48 statements) for the four topics that previously lacked T/F coverage: head and neck, urinalysis/CSF, fluid-electrolyte/acid-base, and diagnostic proteins/enzymes/lipids.

The glucose/diabetes topic already had T/F coverage, so it was not duplicated. MCQ answer positions are balanced, open-answer synonyms are present, and terminology clues were checked for answer leakage. New material remains unverified.

### Current coverage after batch 16

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 168 |
| Topics still missing an MCQ file | 190 |
| Terms topic files | 168 |
| Topics still missing a terms file | 190 |
| T/F stems in the banks | 665 |
| Curriculum topics represented in T/F | 170 |
| Topics still missing T/F coverage | 188 |
| MCQ files listed in manifest | 194 |
| Terms files listed in manifest | 177 |

Pathology now has 26 remaining MCQ/terms topic gaps and 31 remaining T/F gaps.


## Batch 17 — fourth Pathology content batch

Added five Chemical Pathology topics:

- 40 MCQs and 25 terminology prompts across calcium/phosphate and metabolic bone disease, liver/renal/GI function tests, endocrine chemical pathology, vitamins/trace elements/nutritional disorders, and tumour markers.
- 15 source-linked T/F stems (60 statements) across the same five topics.

The new material includes interpretation limits for common tests, not just memorised reference values. MCQ answer positions are balanced, open-answer synonyms are present, and terminology clues were checked for answer leakage. Generated content remains unverified.

### Current coverage after batch 17

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 173 |
| Topics still missing an MCQ file | 185 |
| Terms topic files | 173 |
| Topics still missing a terms file | 185 |
| T/F stems in the banks | 680 |
| Curriculum topics represented in T/F | 175 |
| Topics still missing T/F coverage | 183 |
| MCQ files listed in manifest | 200 |
| Terms files listed in manifest | 182 |

Pathology now has 21 remaining MCQ/terms topic gaps and 26 remaining T/F gaps.


## Batch 18 — fifth Pathology content batch

Added five Haematology topics:

- 40 MCQs and 25 terminology prompts across haemolytic anaemias/haemoglobinopathies, aplastic anaemia/leukaemias/lymphomas, myeloproliferative disorders/myeloma, blood groups/transfusion, and thrombosis.
- 15 source-linked T/F stems (60 statements) across the same five topics.

The MCQs have balanced answer positions and accepted open-answer synonyms. Terminology clues were checked for answer leakage. Generated material remains unverified.

### Current coverage after batch 18

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 178 |
| Topics still missing an MCQ file | 180 |
| Terms topic files | 178 |
| Topics still missing a terms file | 180 |
| T/F stems in the banks | 695 |
| Curriculum topics represented in T/F | 180 |
| Topics still missing T/F coverage | 178 |
| MCQ files listed in manifest | 206 |
| Terms files listed in manifest | 187 |

Pathology now has 16 remaining MCQ/terms topic gaps and 21 remaining T/F gaps.


## Batch 19 — sixth Pathology content batch

Added five further Haematology/Immunology/Microbiology topics:

- 40 MCQs and 25 terminology prompts across anaemias, haemostasis/bleeding disorders, HLA/autoimmunity/immunodeficiency, vaccines/serology, and mycobacteria/chlamydia/rickettsia/venereology.
- 9 source-linked T/F stems (36 statements) for the three topics that previously lacked T/F coverage: HLA/autoimmunity, vaccines/serology, and the selected bacterial pathogens.

The anaemia and haemostasis topics already had T/F coverage. MCQ answer positions are balanced, accepted synonyms are present, and terminology clues were checked for answer leakage. Generated material remains unverified.

### Current coverage after batch 19

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 183 |
| Topics still missing an MCQ file | 175 |
| Terms topic files | 183 |
| Topics still missing a terms file | 175 |
| T/F stems in the banks | 704 |
| Curriculum topics represented in T/F | 183 |
| Topics still missing T/F coverage | 175 |
| MCQ files listed in manifest | 212 |
| Terms files listed in manifest | 192 |

Pathology now has 11 remaining MCQ/terms topic gaps and 18 remaining T/F gaps.


## Batch 20 — seventh Pathology content batch

Added five Virology/Parasitology topics:

- 40 MCQs and 25 terminology prompts across HIV/AIDS, other viruses, fungi, malaria/blood parasites, and intestinal/tissue helminths.
- 12 source-linked T/F stems (48 statements) for the four topics that previously lacked T/F coverage: viruses, fungi, malaria/blood parasites, and helminths.

HIV/AIDS already had T/F coverage, so it was not duplicated. MCQ answer positions are balanced, accepted synonyms are present, and terminology clues were checked for answer leakage. Generated material remains unverified.

### Current coverage after batch 20

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 188 |
| Topics still missing an MCQ file | 170 |
| Terms topic files | 188 |
| Topics still missing a terms file | 170 |
| T/F stems in the banks | 716 |
| Curriculum topics represented in T/F | 187 |
| Topics still missing T/F coverage | 171 |
| MCQ files listed in manifest | 218 |
| Terms files listed in manifest | 197 |

Pathology now has 6 remaining MCQ/terms topic gaps and 14 remaining T/F gaps.


## Batch 21 — eighth Pathology content batch

Completed the remaining Pathology MCQ and terminology topic files:

- 48 MCQs and 30 terminology prompts across systemic/hospital-acquired infections, antimicrobial chemotherapy/zoonoses, wounds/firearms/road traffic injuries, asphyxia/drowning/burns, poisoning/alcohol, and medico-legal reports/court.
- 18 source-linked T/F stems (72 statements) across those six topics.

**All 54 Pathology curriculum topics now have MCQ and terminology files.** Eight Pathology topics still need T/F coverage; these are topics that already had MCQs and terms, so the remaining work is T/F-only. MCQ answer positions are balanced, open-answer synonyms are present, and terminology clues were checked for answer leakage. Generated material remains unverified.

### Current coverage after batch 21

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 194 |
| Topics still missing an MCQ file | 164 |
| Terms topic files | 194 |
| Topics still missing a terms file | 164 |
| T/F stems in the banks | 734 |
| Curriculum topics represented in T/F | 193 |
| Topics still missing T/F coverage | 165 |
| MCQ files listed in manifest | 225 |
| Terms files listed in manifest | 207 |

Pathology now has complete MCQ and terminology topic-file coverage. Eight T/F-only topic gaps remain in Pathology.


## Batch 22 — ninth Pathology content batch: T/F completion

Added 24 source-linked T/F stems (96 statements) for the final eight Pathology topics that previously had MCQ and terminology files but no T/F coverage:

- Genetic basis of disease
- Disorders of nutrition
- Laboratory principles, specimens and reference values
- Blood counts, films and routine tests
- Lymphocytes, immunoglobulins, complement and cytokines
- Gram-positive and Gram-negative bacteria
- Enteric infections and typhoid
- Medico-legal system and death

**Pathology now has complete topic-file coverage across MCQs, terminology and T/F for all 54 curriculum topics.** This is file coverage, not academic verification; the generated items remain explicitly unverified and require subject-expert review.

### Current coverage after batch 22

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| MCQ topic files | 194 |
| Topics still missing an MCQ file | 164 |
| Terms topic files | 194 |
| Topics still missing a terms file | 164 |
| T/F stems in the banks | 758 |
| Curriculum topics represented in T/F | 201 |
| Topics still missing T/F coverage | 157 |
| MCQ files listed in manifest | 231 |
| Terms files listed in manifest | 203 |

Pathology is complete for topic-file coverage. The remaining global gaps are outside Pathology.


## Batch 23 — first Internal Medicine content batch

Added five Internal Medicine topics:

- 40 MCQs and 25 terminology prompts across general medicine, cardiology, respiratory medicine, gastroenterology/hepatology, and endocrinology/diabetes.
- 15 source-linked T/F stems (60 statements) across those same five topics.

MCQ answer positions are balanced, accepted open-answer synonyms are present, and terminology clues were checked for answer leakage. The content remains unverified.

### Current global coverage after batch 23

| Measure | Current |
|---|---:|
| MDCN curriculum topics | 358 |
| Topics with MCQ files | 218 |
| Topics still missing MCQ files | 140 |
| Topics with terminology files | 222 |
| Topics still missing terminology files | 136 |
| T/F stems in the banks | 773 |
| Curriculum topics represented in T/F | 206 |
| Topics still missing T/F coverage | 152 |
| Question-bank files listed in manifest | 254 |
| Terminology files listed in manifest | 231 |

### Subject-level status

| Subject | MCQ | Terms | T/F |
|---|---:|---:|---:|
| Anatomy | 47/51 | 51/51 | 51/51 |
| Physiology | 51/51 | 51/51 | 51/51 |
| Biochemistry | 17/17 | 17/17 | 17/17 |
| Behavioural Sciences | 3/3 | 3/3 | 3/3 |
| Pharmacology and Therapeutics | 25/25 | 25/25 | 25/25 |
| Pathology | 54/54 | 54/54 | 54/54 |
| Internal Medicine | 17/17 | 17/17 | 5/17 |
| Surgery | 4/51 | 4/51 | 0/51 |
| Obstetrics and Gynaecology | 0/19 | 0/19 | 0/19 |
| Paediatrics and Child Health | 0/15 | 0/15 | 0/15 |
| Psychiatry | 0/12 | 0/12 | 0/12 |
| Community Health | 0/20 | 0/20 | 0/20 |
| Family Medicine | 0/5 | 0/5 | 0/5 |
| Radiology | 0/12 | 0/12 | 0/12 |
| Medical Ethics and Jurisprudence | 0/6 | 0/6 | 0/6 |

Anatomy, Physiology, Biochemistry, Behavioural Sciences, Pharmacology and Pathology have complete T/F topic-file coverage. Internal Medicine has complete MCQ and terminology topic-file coverage; 12 of its topics still need T/F coverage.

All counts describe file/topic coverage, not academic verification or question-bank depth.


## Batch 24 — vessels and nerves source expansion

Expanded existing Anatomy topic banks using the FUHSO lecture document *Vessels and Nerves*:

- 19 MCQs added to `ga-nerves-and-blood-vessels` (100 total in that topic file).
- 8 MCQs added to `gh-nervous-tissue` (33 total in that topic file).
- 10 describe-it terms added to `terms-ga-nerves-and-blood-vessels` (26 total).
- 8 describe-it terms added to `terms-gh-nervous-tissue` (18 total).
- 5 T/F stems added to the existing `tf-core-expansion` bank, comprising 23 independently marked statements. The five stems deliberately use varied answer distributions, including all-true and all-false sets.

The additions cover vessel-wall layers, capillaries and sinusoids, arterial connections, vascular and lymphatic supply, spinal nerve roots and rami, dermatomes, autonomic pathways, neuron classes, neuroglia, peripheral nerve sheaths and nerve injury. Existing topic IDs and manifest registrations were reused; no new topic IDs or manifest entries were required. All newly generated MCQs and T/F stems remain unverified.


## Batch 25 — lower limb osteology, anterior thigh, gluteal region and hip joint

Expanded the existing `gr-lower-limb` topic using Prof. Akinlolu's 47-page *Updated Notes on Osteology of Lower Limb and Hip Joint* (24 January 2024):

- 25 original MCQs added to `data/questions/gr-lower-limb.json` (bank total: 190).
- 13 describe-it terms added to `data/terms-gr-lower-limb.json` (bank total: 55).
- 5 T/F stems added to `data/questions/tf-core-expansion.json`, each with 4–5 independently explained statements.
- MCQ answer positions were deliberately varied across all four options. T/F answer distributions vary, including an all-true set and mixed sets; no fixed true/false ratio was imposed.
- All generated questions remain `verified:false` / `draft-unverified` pending academic review. No new topic IDs or manifest entries were required.

Coverage added includes hip bone development and surface landmarks, avulsion fractures, coxa vara/valga, tibial nutrient artery injury, femoral nerve and anterior thigh muscles, fascia lata and iliotibial tract, gluteal muscle testing and gait, Trendelenburg mechanism, hip joint labrum and capsular ligaments, articular nerve supply, retinacular blood supply and radiographic Shenton line.

The source's diagrams were also inspected: page 40 illustrates gluteus maximus testing and Trendelenburg pelvic drop; page 41 shows abductor testing; pages 42–43 depict the hip joint, capsule and ligaments; page 44 maps hip movements, articular innervation and femoral-head vessels; page 45 illustrates capsular winding in extension and radiographic hip reference lines.


## Upper-limb osteology expansion — 4 December 2026

Processed **03. FUHSO Osteology of the upper and lower limbs.pptx** (110-slide presentation). The upper-limb content was mapped to the existing `gr-upper-limb` topic; no new topic ID was created. The pass covered clavicle, scapula, humerus, radius, ulna, carpal bones, metacarpals, phalanges, ossification and clinical fracture patterns. Relevant slide diagrams and clinical summary slides were considered alongside extracted slide text.

- Added **35 MCQs** (IDs `gr-upper-limb-329`–`gr-upper-limb-363`); topic total: **363 MCQs**.
- Added **20 terms** to `terms-gr-upper-limb.json`; topic total: **105 terms**.
- Added **5 true/false sets** with **23 statements** to `tf-core-expansion.json`. Each set contains 4–5 statements; truth-value distributions vary.
- The five T/F answer distributions are deliberately mixed (5T/0F, 2T/2F, 1T/4F, 2T/2F and 2T/3F), avoiding a repeated truth-value pattern.
- All generated questions and T/F sets remain `verified: false` / `draft-unverified` pending academic review.
- Structural checks passed for unique IDs, four MCQ options, valid answer indices, explanations, T/F set lengths and statement explanations. Full application tests and independent academic verification were not run.


## Pectoral region expansion — 4 December 2026

Processed **05. Anatomy of the Pectoral Region** (30-slide presentation by Dr. Onoja). Content was mapped to the existing `gr-upper-limb` topic under pectoral-region subtopics; no new topic ID was created. The pass covered regional muscles, clavicle and its attachments, fascial layers, clavipectoral fascia, and long thoracic nerve injury. Diagrams were reviewed, including clavicular attachments (slides 9–14), muscle attachments and actions (slides 16–25), winged scapula (slide 26), the suspensory ligament of the axilla (slide 27), and structures piercing clavipectoral fascia (slide 29).

- Added **26 MCQs** (IDs `gr-upper-limb-385`–`gr-upper-limb-410`); topic total: **410 MCQs**.
- Added **10 terms** to `terms-gr-upper-limb.json`; topic total: **120 terms**.
- Added **5 T/F sets** with **23 statements**. Each set contains 4–5 independently explained statements; truth-value distributions vary.
- New content remains `verified: false` / `draft-unverified` pending academic review. Structural checks passed; full application tests and independent academic verification were not run.


## Surface and living anatomy of the upper limb — 4 December 2026

Processed Prof. Akinlolu's 18-page **Surface and Living Anatomy of the Upper Limb** lecture (17 January 2024). Content was mapped to existing `gr-upper-limb`; no new topic ID was created. Coverage includes surface regions, scapular and elbow landmarks, limb measurement, superficial veins and venepuncture, brachial and radial arterial palpation, anatomical snuffbox, Kaplan's cardinal line, superficial palmar arch and triangle of auscultation. Diagrams on pages 2–4 and 7–18 were considered, including elbow alignment, median cubital vein and bicipital aponeurosis, radial pulse and snuffbox, and Kaplan's line.

- Added **32 MCQs** (IDs `gr-upper-limb-411`–`gr-upper-limb-442`); topic total: **442 MCQs**.
- Added **10 terms**; topic total: **130 terms**.
- Added **5 T/F sets** with **21 statements**. Each set contains 4–5 independently explained statements; answer distributions vary.
- New content remains `verified: false` / `draft-unverified` pending academic review. Structural checks passed; full application tests and independent academic verification were not run.


## Development of limbs — 4 December 2026

Processed J. Ochai's 28-slide **Development of Limbs** presentation (ANAT 205, April 2023). Content was mapped to the existing `se-musculoskeletal-system-and-ossification` topic. Coverage includes limb bud origin and timing, HOX positioning, AER/progress-zone activity, ZPA patterning, handplate and footplate formation, digital rays and interdigital cell death, nail fields, cartilage models, primary and secondary ossification centres, epiphyseal growth, limb rotation, and congenital limb anomalies. Visual material on pages 4–16 and 21–23 was considered, including limb-bud histology, AER illustrations, digital separation stages (48, 51 and 56 days), cartilage-model sequence, endochondral ossification and anomaly examples.

- Added **40 MCQs** (IDs `se-musculoskeletal-system-and-ossification-026`–`se-musculoskeletal-system-and-ossification-65`); topic total: **65 MCQs**.
- Added **15 terms** to the matching term bank; topic total: **20 terms**.
- Added **5 T/F sets** with **23 statements**; each set has 4–5 explained statements and varied answer distributions.
- New content remains `verified: false` / `draft-unverified` pending academic review. Structural checks passed; full application tests and independent academic verification were not run.


## Immunology lecture expansion — 4 December 2026

Processed **11. IMMUNOLOGY.pptx** (96-slide presentation). Content was mapped to the existing Pathology > Immunology topic IDs; no new curriculum topics or manifest registrations were needed. The pass covered innate and adaptive immunity, lymphoid organs, leukocyte recruitment and phagocytosis, antigen presentation and MHC, immunoglobulin classes, complement, cytokines, immune deficiency, autoimmunity, hypersensitivity, immunisation, vaccine types and herd immunity. Relevant diagrams were considered, including the adaptive immune response pathway (page 12), MHC presentation (pages 37–39), antibody structure (page 50), complement activation (pages 58–60), and primary/secondary antibody response graphs (pages 33–34).

- Added **10 MCQs** to `pai-lymphocytes-immunoglobulins-complement-and-cytok` (bank total: **35**).
- Added **14 MCQs** to `pai-hla-autoimmunity-and-immunodeficiency` (bank total: **22**).
- Added **15 MCQs** to `pai-vaccines-and-serology` (bank total: **23**).
- The existing `pai-hypersensitivity-and-allergy` MCQ bank was retained at **36** because its current coverage already substantially exceeds the lecture's hypersensitivity content; its terminology bank was expanded.
- Added **20 terminology prompts** across the four matching Immunology term banks. Updated totals: lymphocytes/immunoglobulins/complement/cytokines **11**, hypersensitivity/allergy **14**, HLA/autoimmunity/immunodeficiency **10**, vaccines/serology **10**.
- Added **5 T/F stems** to the existing `tf-core-expansion` bank, comprising **22 independently marked statements**. Each stem contains 4–5 statements; distributions vary and include all-true, all-false and mixed sets.
- MCQ answer positions were redistributed across all four options (new-question answer counts: 10-question bank 2/3/3/2; 14-question bank 3/4/4/3; 15-question bank 4/4/4/3). Distractors were reviewed for plausibility and explanations were written to teach the underlying mechanism.
- Structural checks confirmed unique MCQ/T/F IDs, four options per MCQ, valid answer indices, explanations for every MCQ and T/F statement, unique term names within each term bank, and 4–5 statements per T/F stem.
- All new content remains `verified: false` / `draft-unverified` pending subject review. Full application regression tests and independent academic verification were not run.

**Source limitation:** The lecture's displayed Nigerian immunisation schedule and some broad contraindication statements may be dated or oversimplified. They were not reproduced as current clinical guidance; schedules and vaccine-specific contraindications should be checked against current national guidance before publication.


## Immunology lecture expansion — Physiology mapping — 4 December 2026

The 96-slide 11. IMMUNOLOGY_084103(1).pptx presentation was also mapped to the existing Physiology > Blood and body fluids > White blood cells and immunity topic (pb-white-blood-cells-and-immunity). This complements the separate Pathology Immunology expansion; it does not replace those Pathology topic assignments. The Physiology pass emphasises leukocyte and lymphocyte function, innate and adaptive defence, primary and secondary lymphoid organs, antigen presentation, MHC restriction, antibody classes, complement activity, cytokine signalling and active/passive immunisation.

- Added **20 MCQs** (IDs pb-white-blood-cells-and-immunity-069–088); topic total: **88 MCQs**.
- Added **5 terminology prompts**; topic total: **18 terms**.
- Added **5 T/F stems** with **20 independently marked statements** to the existing tf-core-expansion bank. Each stem contains four statements with statement-specific explanations and varied true/false distributions.
- MCQ answer positions were balanced across A–D (5 each). Distractors are designed to be plausible, and explanations teach the underlying physiology and immunological mechanisms.
- Structural checks confirmed unique IDs, four options per MCQ, valid answer indices, explanations and open-answer companions; terminology names are unique within the topic bank; T/F sets contain four independently explained statements each.
- New content remains verified:false / draft-unverified pending academic review. No new topic ID or manifest registration was required. Full application regression tests and independent academic verification were not run.


## Smooth and cardiac muscle contraction — Physiology — 5 December 2026

Processed **08. SMOOTH AND CARDIAC MUSCLE CONTRACTION.pptx** (20-slide Physiology presentation). Content was mapped to the existing `phys-muscle` and `pc-cardiac-muscle-and-the-cardiac-cycle` topic IDs. Smooth-muscle coverage includes cell structure, unitary and multi-unit organisation, calcium-calmodulin signalling, MLCK-mediated myosin phosphorylation, latch-bridge maintenance, relaxation by myosin light-chain phosphatase, autonomic varicosities, hormonal and local regulation, nitric oxide, stretch responses and plasticity. Cardiac-muscle coverage includes sarcomeric structure, intercalated discs, desmosomes, gap junctions, L-type calcium entry, ryanodine receptor activation and calcium-induced calcium release. The final slide is a closing meme and contains no examinable physiology content.

- Added **15 MCQs** to `phys-muscle` (IDs `mus-119`–`mus-133`); topic total: **133 MCQs**.
- Added **10 MCQs** to `pc-cardiac-muscle-and-the-cardiac-cycle` (IDs `pc-cardiac-muscle-and-the-cardiac-cycle-052`–`061`); topic total: **61 MCQs**.
- Added **5 terminology prompts** to the smooth-muscle term bank (topic total: **25**) and **3 terminology prompts** to the cardiac-muscle term bank (topic total: **15**).
- Added **5 T/F stems** with **20 independently marked statements** to `tf-core-expansion`: three smooth-muscle sets and two cardiac-muscle sets. Each stem contains four statements with individual explanations and varied answer distributions.
- MCQ answer positions were balanced across A–D within each topic batch. All new content remains `verified: false` / `draft-unverified` pending academic review. Structural checks passed; full application regression tests and independent academic verification were not run.

**Source boundary:** Questions were kept within the presentation's stated scope. More detailed clinical electrophysiology, cardiac-cycle interpretation and additional calcium-handling mechanisms not developed in the slides were not treated as source-derived content.


## Introduction to Physiology and the Autonomic Nervous System — 5 December 2026

Processed **12. INTRODUCTION TO PHYSIOLOGY AND THE AUTONOMIC NERVOUS SYSTEM.pptx** (24 slides). Neuron material was mapped to `pl-excitable-tissues-and-action-potentials`; autonomic organisation and chemical transmission were mapped to `pl-synapses-and-neurotransmitters`. No new curriculum topic IDs were introduced.

- Added **15 neuron MCQs** (classification by number of poles, function and axon length; cell body, dendrites, axon, Nissl bodies and neurotrophins). Topic total: **189 MCQs**.
- Added **15 autonomic nervous system MCQs** (homeostatic role, effector distribution, sympathetic and parasympathetic divisions, craniosacral/thoracolumbar outflow, cranial and sacral origins, ganglionic relay and autonomic transmitters). Topic total: **89 MCQs**.
- Added **6 neuron terminology prompts** and **8 autonomic terminology prompts**.
- Added **5 T/F stems** with **20 independently explained statements** (two neuron-focused and three ANS-focused). All stems contain four statements and use varied true/false distributions.
- Correct-option positions were balanced across A–D within each MCQ batch. All new items remain `verified: false` / `draft-unverified`. Structural validation passed; full app regression tests and independent academic verification were not run.

**Source handling:** The autonomic pathway diagram on slide 22 was used to ground the distribution of sympathetic and parasympathetic pathways to organs. Slide 23 requests an organ-specific action table, but the presentation does not provide the corresponding actions; no unsupported table was invented. The sweat-gland cholinergic exception was retained. The slide's additional claim about cholinergic sympathetic fibres to skeletal-muscle blood vessels was not used as a general rule because it is context-dependent and requires clarification before assessment use.


## BCHM 204 — Amino Acid Chemistry and Metabolism — 5 December 2026

Processed **1. BCHM 204.pptx** (73 slides), using extracted slide text and rendered diagrams/tables. Content was mapped to existing topics: `bc-amino-acids-and-proteins`, `bc-metabolism-of-biomolecules`, and `bc-inborn-errors-of-metabolism`. No new topic IDs were created.

- Added **20 MCQs** to Amino acids and proteins (classification, chirality, pI, glucogenic/ketogenic fates, peptide bonds, protein structure, conjugated proteins, gastric and intestinal digestion, and amino acid absorption). Topic total: **140**.
- Added **22 MCQs** to Metabolism of biomolecules (transamination, PLP, oxidative and non-oxidative deamination, glutamine and alanine nitrogen transport, nitrogen balance, urea-cycle reactions, regulation and ammonia toxicity). Topic total: **370**.
- Added **5 MCQs** to Inborn errors of metabolism (proximal urea-cycle defects, OTC deficiency, orotic aciduria and argininosuccinic aciduria). Topic total: **55**.
- Added **18 terminology prompts** across the three corresponding term banks (6, 9 and 3 respectively; existing overlapping entries were reused rather than duplicated).
- Added **5 T/F stems** containing **20 individually explained statements**, with varied true/false distributions.
- Correct-option positions were balanced across A–D in the 20- and 22-question batches. New MCQs include open-answer companions and remain `verified: false`; T/F entries remain `draft-unverified`.

**Visual source details used:** the α-helix and β-sheet diagrams on slide 29 informed secondary-structure questions; the pancreatic zymogen activation diagram and protease-specificity table on slide 43 informed enzyme activation and cleavage-specificity coverage; and the urea-cycle pathway diagram on slide 66 informed the compartmental sequence, intermediates and enzyme steps. The N-acetylglutamate regulation diagram on slide 67 informed CPS-I regulation questions.

**Academic caveats:** The slide's blanket statement that all amino acids are exclusively L-configured is not used as an absolute because glycine is achiral. The slide's list of ten essential amino acids is retained only as legacy course context; current classification distinguishes nine generally essential amino acids in healthy adults from conditionally essential amino acids such as arginine during growth or illness. The simplified claim that D-amino acids are transported by passive diffusion was not turned into an assessment item. All new content requires academic review; structural checks passed, but full application regression tests were not run.



## Embryology of the cardiovascular system — Anatomy — 5 December 2026

Processed **5. EMBRYOLOGY OF THE CVS.pdf** (74 pages). Content was mapped to the existing Anatomy > Systemic embryology topic `se-cardiovascular-system`; no new topic ID or manifest registration was required. The source covers early angiogenesis and haematopoiesis, cardiogenic-field establishment, embryonic folding and heart-tube formation, cardiac looping, atrial and ventricular septation, atrioventricular and semilunar valve formation, molecular regulation, and selected congenital cardiovascular anomalies. Relevant diagrams were considered alongside extracted text, including blood-island formation and vascular plexus development (pages 4–6), cardiogenic-field positioning and heart-tube fusion (pages 14–26), primitive heart-tube dilatations and looping (pages 27–30), atrial and ventricular septation (pages 36–49), and congenital defects (pages 56–73).

- Added **25 MCQs** (IDs `se-cardiovascular-system-031`–`se-cardiovascular-system-055`); topic total: **55 MCQs**.
- Added **12 terminology prompts** to `terms-se-cardiovascular-system.json`; topic total: **22 terms**.
- Added **5 T/F stems** to `tf-core-expansion.json`, each containing **4–5 independently explained statements** (22 statements total). Truth-value distributions vary, including an all-false set and mixed sets (4 true/1 false, 0/4, 3/1, 1/3 and 3/2).
- MCQs retain four options, valid answer indices, explanations and open-answer companions. Correct-option positions were varied across A–D; distractors were written to test nearby embryological concepts rather than implausible alternatives.
- All new MCQs and T/F stems remain `verified: false` / `draft-unverified` pending academic review. Structural validation passed for unique IDs, four distinct options, answer-index bounds, explanations, open-answer companions, term uniqueness and T/F set shape.

**Source boundary:** The document lists fetal circulation in its scope but does not provide substantive fetal-circulation teaching content in its 74 pages. No fetal-circulation question set was generated from this source. Questions were limited to topics supported by the document; detailed conducting-system development was not expanded because the source only names it in the scope.


## Embryology of the urinary system — Anatomy — 5 December 2026

Processed **33. FUHSO EMBRYOLOGY OF THE URINARY SYSTEM.pptx** (68 slides). Content was mapped to the existing Anatomy > Systemic embryology topic `se-genitourinary-system`; the topic already contains general genitourinary and reproductive-duct questions, so urinary-development items were added to that matching bank without creating a new topic ID. Slide diagrams were considered alongside the text, including urogenital-ridge formation (slides 3–5), successive renal systems (slides 10–14), metanephric induction and nephron formation (slides 18–30), renal ascent and vascular changes (slides 32–35), bladder and urethral development (slides 38–53), and congenital anomalies (slides 54–67).

- Added **46 MCQs** (IDs `se-genitourinary-system-026`–`se-genitourinary-system-071`); topic bank total: **71 MCQs**.
- Added **14 terminology prompts** to `terms-se-genitourinary-system.json`; topic total: **19 terms**.
- Added **5 T/F stems** to `tf-core-expansion.json`, each with five independently explained statements (**25 statements**).
- Coverage includes pronephros, mesonephros and metanephros; ureteric-bud and metanephric-blastema derivatives; nephron formation; molecular regulation (WT1, GDNF/RET, PAX2 and WNT4); fetal renal function; kidney ascent and vascularisation; cloacal and urogenital-sinus partitioning; bladder, trigone, urachus and urethral development; and selected congenital anomalies.
- MCQs have four distinct options, explanations and open-answer companions. Correct answer positions were distributed across A–D. T/F sets use varied truth-value distributions and explain each statement. All new items remain unverified pending academic review.

**Source boundary:** Questions were restricted to content presented in the 68-slide deck. The deck's stated gene pathways and clinical descriptions were retained at the level presented; no additional disease mechanisms or external embryology details were silently introduced.


## Histology of GIT I and II — Anatomy — 5 December 2026

Processed the 77-page **HISTOLOGY OF GIT I AND II** presentation. Content was mapped to the existing Anatomy > Histology > Digestive System bank (`histo-sh-digestive-system`) and existing digestive-system terminology topic (`sh-digestive-system`). No new topic ID was created. Both parsed slide text and labelled histological illustrations were considered, including the lip section (page 5), tongue papillae and taste buds (pages 10–16), dental section (page 22), gut-wall organisation (page 24), oesophagus (pages 30–32), fundic and pyloric stomach (pages 34–46), small-intestinal villi and glands (pages 48–61), colon and appendix (pages 63–71), and anorectal junction (pages 75–76).

- Added **52 MCQs** (IDs `histo-sh-digestive-system-23a`–`histo-sh-digestive-system-24z`); digestive histology bank total: **105 MCQs**.
- Added **19 terminology prompts** to `data/terms-sh-digestive-system.json`; terminology topic total: **31 terms**.
- Added **5 T/F sets** to `data/questions/tf-histology-batch-01.json`, each containing five independently explained statements (**25 statements**).
- Coverage includes oral mucosa, lip, tongue papillae and taste buds, teeth, gut-wall layers and nerve plexuses, oesophagus, gastric regions and cell types, small-intestinal specialisations, colon, appendix and anorectal junction.
- All new MCQs have four distinct options and explanations. T/F statements have independent explanations and varied truth-value distributions. All new records remain unverified pending academic review.

**Source boundary:** Content was limited to the material in the 77-page presentation. Existing pancreas, liver and gallbladder questions were retained; this expansion concentrated on the additional oral and alimentary-tract histology described in this source. No additional histological facts were silently imported.


## Anterior abdominal wall and peritoneum — Anatomy — 5 December 2026

Processed **15. PROF. AKINLOLU - ANTERIOR ABDOMINAL WALL AND PERITONEUM(1).pdf** (37 pages). Content was mapped to the existing Anatomy > Regional / gross anatomy topic `gr-abdomen-pelvis-and-perineum`; no new topic ID or duplicate bank was created. Both parsed text and the labelled anatomical plates were considered, including abdominal surface planes and regions (pages 3–4), inguinal canal and hernia anatomy (pages 5, 8–11), abdominal-wall layers and rectus sheath (pages 7–13), abdominal-wall neurovascular supply (pages 13–15), peritoneal relationships and pain (pages 16–17), peritoneal folds and omenta (pages 18–20), and the omental bursa and epiploic foramen (pages 19–21 and 36).

- Added **31 MCQs** (IDs `APP-329`–`APP-359`) to `data/questions/gr-abdomen-pelvis-and-perineum.json`; topic bank total: **356 MCQs**.
- Added **16 terminology prompts** to `data/terms-gr-abdomen-pelvis-and-perineum.json`; terminology topic total: **58 terms**.
- Added **5 T/F sets** to the existing `data/questions/tf-core-expansion.json`, each containing five independently explained statements (**25 statements**). Truth distributions vary across the sets (4/1, 0/5, 2/3, 3/2 and 4/1).
- MCQ coverage includes abdominal reference planes and surface landmarks, linea semilunaris, flat abdominal muscles, conjoint tendon, rectus sheath and arcuate line, epigastric vessels, thoracoabdominal nerves, fascial spread of urine, inguinal rings and hernia relationships, peritoneal layers and pain, mesenteries and omenta, the epiploic foramen, retroperitoneal relationships, and dependent peritoneal recesses.
- MCQs have four distinct options, open-answer companions and explanations. Correct-answer positions are balanced across A–D (8, 8, 8 and 7). T/F items have statement-specific explanations. New material remains unverified pending academic review.

**Source boundary:** Questions focus on material covered in the 37-page document and its anatomical illustrations. Standard anatomical relationships were used where needed to phrase clinically accurate examination items; the source's simplified or imprecise descriptions were not copied as authoritative facts. No claim of academic verification is made.


## SVC, aorta, pulmonary trunk, internal thoracic artery and azygos veins — Anatomy — 5 December 2026

Processed **9. PROF. AKINLOLU - SVC, AORTA, PULM. TRUNK, ITA & AZYGOS VEINS.pdf** (20 pages). Mapped to the existing Anatomy > Regional / gross anatomy topic `gr-thorax`; no new topic ID or duplicate bank was created. Parsed text was reviewed alongside the labelled diagrams and tables, including the azygos/hemiazygos schematic and posterior mediastinal dissection (pages 1–4), SVC and brachiocephalic vein diagrams and collateral pathways (pages 5–6), ascending aorta and arch relations (pages 7–8), descending thoracic aorta and branches (page 9), pulmonary trunk and clinical anatomy (pages 10–12), arterial summary tables (page 13), internal thoracic artery course, relations and branches (page 14), and thoracic dissection plates (pages 15–19).

- Added **36 MCQs** (IDs `GRTH-176`–`GRTH-211`) to `data/questions/gr-thorax.json`; thorax bank total: **211 MCQs**.
- Added **13 new terminology prompts** to `data/terms-gr-thorax.json`; terminology topic total: **49 terms**. Existing entries for overlapping terms were retained rather than duplicated.
- Added **5 T/F sets** to `data/questions/tf-core-expansion.json`, each with five statements and statement-specific explanations (**25 statements**). Truth distributions are **5, 1, 2, 3 and 2 true statements**, avoiding a repeated fixed pattern.
- MCQ coverage includes formation, course, relations and tributaries of the azygos, hemiazygos and accessory hemiazygos veins; SVC formation, relations and collateral routes above or below the azygos entry; brachiocephalic veins; aortic root, sinuses, arch branches, descending thoracic aorta and branches; coarctation and rib notching; pulmonary trunk, pulmonary arteries, ductus arteriosus and catheter route; and internal thoracic artery origin, branches, accompanying veins and coronary bypass use.
- MCQs have four distinct options, open-answer companions and explanations. Correct-option positions are evenly distributed across A–D (**9 each**). T/F items have individual explanations. New material remains unverified pending academic review.

**Source boundary:** The expansion follows the scope and terminology of the 20-page handout and its illustrations. Where the handout gives approximate levels or variable vascular origins, questions use appropriately qualified wording. New questions are not marked academically verified.


## Pelvic walls, fascia and peritoneum — Anatomy — 5 December 2026

Processed **28. FUHSO PELVIC WALLS, FASCIA AND PERITONEUM.ppt** (89 slides). Mapped to the existing Anatomy topic `gr-abdomen-pelvis-and-perineum`; no new topic ID or duplicate bank was created. Parsed slide text was reviewed together with the rendered anatomical illustrations and tables. Visual material considered included pelvic inlet/outlet and sex differences (slides 3–11), pelvic wall and pelvic diaphragm orientation (slides 14–20), obturator internus and piriformis (slides 21–24), levator ani components and midline openings (slides 25–44), pelvic fascia layers and fascial condensations (slides 45–60), peritoneal reflections and sex-specific pelvic pouches (slides 61–73), pelvic types and obstetric conjugates (slides 74–83), and pelvic floor injury and pouch of Douglas clinical illustrations (slides 84–88).

- Added **33 MCQs** (IDs `APP-390`–`APP-422`) to `data/questions/gr-abdomen-pelvis-and-perineum.json`; abdominal/pelvic Anatomy bank total: **419 MCQs**.
- Added **19 new terminology prompts** to `data/terms-gr-abdomen-pelvis-and-perineum.json`; terminology topic total: **103 terms**. Existing matching terms were retained rather than duplicated.
- Added **5 T/F sets** to `data/questions/tf-core-expansion.json`, each with five independently explained statements (**25 statements**). Truth distributions are **5, 0, 1, 2 and 4 true statements**.
- MCQ coverage includes pelvic inlet and outlet boundaries, greater and lesser pelvis, sex-related pelvic differences, obturator canal, obturator internus and piriformis; levator ani subdivisions, pelvic diaphragm, puborectalis and continence, perineal body; parietal and visceral pelvic fascia, tendinous arches, endopelvic fascia, hypogastric sheath, its laminae and pelvic potential spaces; vesicouterine, rectouterine and rectovesical pouches, broad ligament, paracolpium and Denonvilliers fascia; rectal peritoneal coverage; obstetric conjugate, diagonal conjugate, interspinous distance, pelvic floor injury and culdocentesis.
- MCQs have four distinct options, open-answer companions and explanations. Correct-option positions are well distributed across A–D (**8, 9, 8 and 8**). T/F items have statement-specific explanations. New material remains unverified pending academic review.

**Source boundary:** Questions follow the terminology and level of the 89-slide presentation. The source's anatomical illustrations were used to contextualise spatial relationships, especially the levator ani and pelvic diaphragm (slides 25–44), pelvic fascial spaces and hypogastric sheath (slides 45–60), and peritoneal reflections (slides 61–73). No new question has been marked academically verified.


## Introduction to Renal Physiology — Physiology — 5 December 2026

Processed **1. INTRODUCTION TO RENAL PHYSIOLOGY(1).pptx** (30 slides). Mapped the body-fluid compartment, indicator-dilution, osmotic-shift and oedema material to existing Physiology topics `pb-fluid-compartments` and `pn-fluid-and-electrolyte-balance`; no new topic IDs were created. The slide diagrams on pages 7 and 18–23 were considered alongside the text, including the 70 kg body-water compartment diagram, the three forms of dehydration and the three forms of overhydration.

- Added **12 MCQs** to `pb-fluid-compartments` (IDs `pb-fluid-compartments-061`–`072`); topic total: **72 MCQs**.
- Added **8 MCQs** to `pn-fluid-and-electrolyte-balance` (IDs `fl-038`–`fl-045`); topic total: **45 MCQs**.
- Added **8 terminology prompts** to `terms-pb-fluid-compartments.json` and **2** to `terms-pn-fluid-and-electrolyte-balance.json`; terminology totals: **26** and **5** respectively.
- Added **5 T/F sets** to `tf-core-expansion.json`, each containing four or five independently explained statements (**23 statements** total). Truth distributions vary (4/5, 3/4, 3/5, 4/5 and 3/4 true statements).
- MCQs include open-answer companions, four distinct options and explanations. Correct-option positions are balanced across A–D in each MCQ batch. All new items remain `verified: false` / `draft-unverified` pending academic review.

**Source boundary:** Questions cover body-water distribution, indicator selection and calculations, tonicity and fluid shifts, the stated dehydration/overhydration patterns, capillary hydrostatic and oncotic forces, and the listed causes of oedema. The deck is an introduction to renal physiology and does not substantively teach nephron filtration or tubular urine formation; those topics were not added from this source. Structural checks passed for MCQ shape, option uniqueness, answer bounds, open-answer companions and T/F statement explanations. Full application regression tests and independent academic verification were not run.


## Diuresis, Diuretics and Micturition — Physiology — 5 December 2026

Processed **DIURESIS, DIURETICS AND MICTURTION.pptx** (36 slides; title spelling retained as supplied). Mapped content to the existing Physiology topic IDs `phys-dialysis-diuretics` and `phys-micturition`; no new topic IDs were created.

- Added **12 MCQs** to `phys-dialysis-diuretics` (IDs `phys-dialysis-diuretics-188`–`199`); topic total: **58 MCQs**.
- Added **12 MCQs** to `phys-micturition` (IDs `ren-163`–`174`); topic total: **44 MCQs**.
- Added **11 terminology prompts** to `terms-phys-dialysis-diuretics.json` (term total: **23**) and **12** to `terms-phys-micturition.json` (term total: **17**).
- Added **5 T/F sets**, each with five individually explained statements (**25 statements** total). Truth distributions vary across sets (4/5, 3/5, 4/5, 4/5 and 5/5 true).
- MCQs have four distinct options, explanations and open-answer companions. All new items remain unverified pending academic review.

**Coverage:** Types of diuresis (water, osmotic and pressure); mechanisms and examples of osmotic, loop, thiazide, potassium-sparing, aldosterone-antagonist, carbonic-anhydrase-inhibitor and ADH-related agents; general uses and adverse effects; bladder structure, trigone and rugae; male and female urethra; internal and external sphincters; pelvic, hypogastric and pudendal nerve functions; the micturition reflex and higher-centre control; and atonic, automatic and uninhibited neurogenic bladder and enuresis.

**Source boundary:** The assignment slide (page 26) only directs students to read about the cystometrogram; it does not teach the tracing, phases or interpretation. No cystometrogram questions were invented. The deck's diuretic classification and drug examples were followed as presented rather than silently replacing them with a different pharmacological classification. Structural checks passed for MCQ option count/uniqueness, answer bounds, explanations and open-answer companions, and for T/F statement explanations. Full application regression tests and independent academic verification were not run.
