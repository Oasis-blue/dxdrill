# MB Tracker Anatomy — question-level coverage audit (initial regional-bank pass)

**Audit date:** 5 December 2026  
**Branch:** `main`  
**Scope:** the six regional/gross-anatomy MCQ banks used by the Anatomy tracker crosswalk. This is an initial content-structure and subtopic-inventory pass, not a complete syllabus-to-question reconciliation or academic answer-key review.

## Executive result

The six inspected banks contain **2,046 MCQs** in total. All six have explanations on every record, and all six have unique question IDs. However, none of the records in these six banks is marked `verified: true`. Question volume therefore must not be interpreted as academically verified coverage or exam readiness.

| DxDrill bank | MCQs | Distinct subtopic labels | Level 1 | Level 2 | Level 3 | Missing structured open-answer companion | Exact repeated stems |
|---|---:|---:|---:|---:|---:|---:|---:|
| `gr-upper-limb` | 562 | 115 | 201 | 345 | 16 | 325 | 3 |
| `gr-lower-limb` | 390 | 89 | 143 | 223 | 24 | 266 | 1 |
| `gr-thorax` | 334 | 31 | 116 | 171 | 47 | 74 | 0 |
| `gr-abdomen-pelvis-and-perineum` | 562 | 91 | 164 | 337 | 61 | 78 | 0 |
| `gr-head-face-and-neck` | 86 | 22 | 40 | 36 | 5 | 0 | 0 |
| `gr-neuroanatomy` | 112 | 27 | 60 | 35 | 17 | 2 | 0 |
| **Total** | **2,046** | — | **724** | **1,147** | **170** | **745** | **4** |

The Head, Face and Neck bank has five records whose level is stored as the string `"level 2"` rather than a numeric level; those five are excluded from the numeric level columns above. The table's level columns sum to 81 for that bank, not 86.

## Structural findings

- All six banks have unique IDs and a non-empty explanation for every MCQ.
- No bank has a record marked `verified: true` in this snapshot. Existing explanations are present but have not thereby been academically validated.
- Four exact repeated question stems were found: three in Upper Limb and one in Lower Limb. They are listed below for review; they have different IDs and are not duplicate-ID errors.
- The open-answer column counts records without a usable structured `open.q` plus non-empty `open.accept` array. It identifies missing/legacy companion data, not an invalid MCQ. In Abdomen/Pelvis/Perineum, five older records use a plain string in `open` rather than the structured object.
- The Abdomen/Pelvis/Perineum bank has nine MCQs with five options rather than the usual four-option format. Their answer indices are within range, but they should be reviewed for consistency with the intended MCQ schema.
- Abdomen/Pelvis/Perineum records APP-292 to APP-296 use string-form open answers; APP-297 to APP-300 have five options but structured open-answer objects.
- No stem duplicates were found in Thorax, Abdomen/Pelvis/Perineum, Head/Face/Neck or Neuroanatomy.

### Repeated stems requiring review

| Bank | IDs | Stem |
|---|---|---|
| Upper Limb | `gr-upper-limb-068`, `gr-upper-limb-439` | Which muscle forms the medial boundary of the triangle of auscultation? |
| Upper Limb | `gr-upper-limb-154`, `gr-upper-limb-398` | Which nerves supply pectoralis major? |
| Upper Limb | `gr-upper-limb-176`, `gr-upper-limb-266` | The radial artery enters the palm by passing between the two heads of which muscle? |
| Lower Limb | `gr-lower-limb-142`, `gr-lower-limb-162` | Which nerve leaves the pelvis through the greater sciatic foramen superior to piriformis? |

## Subtopic coverage observations

The banks use many overlapping and differently worded `sub` labels. This makes the raw number of labels a poor proxy for the number of distinct syllabus areas. Examples of the labels actually represented include:

- **Upper Limb:** osteology of shoulder/arm, forearm/hand, pectoral and scapular regions, breast, axilla, brachial plexus, arm compartments, cubital fossa, forearm, wrist/hand, intrinsic hand muscles, joints, vessels and drainage, developmental anatomy, spaces of the hand, and applied anatomy.
- **Lower Limb:** hip/thigh and leg/foot osteology, gluteal region, femoral triangle/sheath/canal, adductor canal, thigh compartments, popliteal fossa, leg compartments, knee, ankle, foot arches, tarsal tunnel, fascia, vessels, lymphatics, plexuses, cutaneous innervation and clinical anatomy.
- **Thorax:** thoracic cage/wall, intercostal muscles/nerves/vessels/lymphatics, diaphragm, pleura/lungs, trachea/bronchi, mediastinum, pericardium/heart, coronary circulation/conduction, posterior mediastinum, great vessels, breast, oesophagus/vagus, autonomic nerves and thoracic embryology. Twenty records have no `sub` label.
- **Abdomen/Pelvis/Perineum:** abdominal wall/inguinal region, peritoneum/mesenteries, stomach/duodenum, bowel/colon, liver/biliary tree, pancreas/spleen, kidneys/ureters/suprarenals, posterior wall/diaphragm, pelvic bones/walls, pelvic floor/fascia, urinary and reproductive viscera, pelvic vessels/nerves, perineum, rectum/anal canal, autonomic nerves and abdominal imaging.
- **Head, Face and Neck:** skull/foramina, scalp/face, parotid/facial nerve, temporal/infratemporal fossae, neck triangles/fascia, thyroid/parathyroid, oral cavity/tongue/pharynx, larynx, nose/sinuses, orbit and ear.
- **Neuroanatomy:** meninges/dural sinuses, ventricles/CSF, spinal cord/tracts, brainstem/cranial nerve nuclei, cerebellum, diencephalon, basal ganglia/internal capsule, cortex, limbic system, cerebral blood supply, clinical neuroanatomy, individual cranial nerves, autonomic pathways and spinal anaesthesia.

This is a bank-level inventory. It does **not** prove that each tracker topic has enough questions, balanced difficulty, or full coverage of every named subcomponent. Some tracker topics map to broad or multiple curriculum IDs, and this initial pass has not yet audited the separate histology, embryology, terminology or T/F banks.

## Source and scope limitations

- The crosswalk supplies the tracker-to-curriculum relationship; this audit inspects the six corresponding regional MCQ files directly.
- The repository's source-reconciliation ledger records that major Anatomy MCQ books/scans have not all been reconciled question by question. OCR, chapter mapping and targeted additions are not complete reconciliation.
- This pass counts question records and inspects subtopic labels, schema fields and exact repeated stems. It does not independently validate every answer/explanation against a textbook or FUHSO lecture source.
- A bank can have a high question count while still missing a tracker subtopic. Conversely, a low count can reflect a narrower topic scope. Coverage must be evaluated against the actual subtopic list, not a volume threshold alone.

## Next audit actions

1. Map each of the 54 Anatomy tracker topics to actual subtopic labels and question IDs in its target bank(s).
2. Check histology and embryology tracker topics against their own question banks rather than regional gross-anatomy banks.
3. Review the four repeated stems and the nine five-option Abdomen/Pelvis/Perineum MCQs.
4. Decide whether to normalize legacy open-answer records and missing open-answer companions, without changing the original MCQ wording or answer keys without review.
5. Check question explanations and answers against supplied FUHSO materials and appropriate standard references; leave all unchecked content unverified.
6. Only after topic-level review should the crosswalk gain a question-coverage status suitable for display in the tracker.

**Integration remains draft-only.** No tracker progress is synchronized with DxDrill, and an Exam-ready tracker status must not be inferred from the existence or volume of a mapped question bank.
