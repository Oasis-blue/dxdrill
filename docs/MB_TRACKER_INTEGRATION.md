# MB Exam Tracker integration

## Current state

The original standalone tracker is preserved at `mb-tracker/mb-tracker.html`. It remains a self-contained HTML/CSS/JavaScript application and is linked from the DxDrill desktop navigation, mobile More menu and footer. The service worker includes it and its topic map in the offline app shell. The tracker has a return-to-DxDrill link at the top; its floating Back to top control stays hidden until the learner has scrolled down the page.

The tracker is not yet merged into DxDrill's SPA. It uses its own local-storage keys (`mb-tracker-v1` for topic mastery and `mb-exam` for the exam date); those keys must not be repurposed or overwritten during integration.

## Topic inventory in the committed source

The actual `D` array in the committed HTML contains 117 unique topic entries:

| Subject | Topics | High-yield |
|---|---:|---:|
| Anatomy | 54 | 29 |
| Physiology | 33 | 17 |
| Biochemistry | 30 | 18 |
| **Total** | **117** | **64** |

A previously reported inventory was Anatomy 49, Physiology 33, Biochemistry 35, with 47 high-yield topics. That inventory has the same overall topic count but a different subject distribution and high-yield count. Do not silently alter the committed source to force either inventory to match. Reconcile the intended list against the original topic plan before editing topic entries or flags.

## Integration principles

1. Preserve the standalone tracker and its local progress format.
2. Create an explicit crosswalk from each tracker topic to one or more stable DxDrill curriculum topic IDs. Do not match solely on similar display names.
3. Keep unmatched, broader, or differently scoped tracker topics explicit in the crosswalk; do not discard them.
4. Do not duplicate DxDrill's existing question-attempt analytics. Tracker mastery and question performance are related but distinct measures.
5. Design any progress import/export or account sync as an explicit, reversible operation. Never overwrite existing local or account progress without a preview and user confirmation.
6. Test the crosswalk for complete coverage, ambiguous matches, and duplicate mappings before enabling any sync.

## Subject crosswalks — drafts

Three first-pass crosswalk files now preserve all 117 tracker entries:

| Subject | Tracker topics | High-yield | Unique DxDrill curriculum IDs referenced | Tracker topics whose mapped targets have MCQ banks |
|---|---:|---:|---:|---:|
| Anatomy | 54 | 29 | 32 | 54/54 |
| Physiology | 33 | 17 | 50 | 33/33 |
| Biochemistry | 30 | 18 | 15 | 30/30 |

Files:
- `mb-tracker/topic-crosswalk-anatomy.draft.json`
- `mb-tracker/topic-crosswalk-physiology.draft.json`
- `mb-tracker/topic-crosswalk-biochemistry.draft.json`

These are draft mappings, not approved sync rules. They distinguish direct, broad, multi-topic, partial-coverage and cross-subject relationships. Cross-subject mappings are explicit where the tracker classifies a topic differently from DxDrill's curriculum (for example, genetics/biotechnology in the Physiology tracker section and cell organelles in the Biochemistry section).

Manifest checks show that every mapped target has an MCQ bank. Question-level coverage audits have now inspected the actual bank records and subtopic labels for all three tracker subjects. Read the subject reports for the evidence, thin areas and scope caveats:
- `docs/MB_TRACKER_ANATOMY_TOPIC_LEVEL_COVERAGE_AUDIT_2026-12-05.md`
- `docs/MB_TRACKER_PHYSIOLOGY_QUESTION_COVERAGE_AUDIT_2026-12-05.md`
- `docs/MB_TRACKER_BIOCHEMISTRY_QUESTION_COVERAGE_AUDIT_2026-12-05.md`

The audits identify CPR/BLS/ACLS as a thin Physiology practice area; ANS and thyroid coverage as areas needing closer review; and Biochemistry gaps around female athlete triad, nutritional assessment/breastfeeding, drug–nutrient interactions, named molecular disorders and HIV/tropical/forensic biochemistry. These are content-work priorities, not reasons to hide the existing mapped banks.

## Tracker-to-practice launch

Each tracker topic now has two explicit actions in its topic sheet:
- **Study / review** opens DxDrill Study mode with immediate explanations.
- **Test yourself** opens DxDrill Exam mode with feedback withheld until submission.

The tracker passes all mapped curriculum topic IDs, including multi-bank and cross-subject mappings. DxDrill opens the normal practice setup, shows the available pool and sections, and lets the learner change the question count. Larger combined pools start with 30 questions selected rather than silently starting a very long all-questions session. The mapping is stored in `mb-tracker/topic-practice-map.js` and cached by the service worker.

This is a launch connection, not a mastery sync. DxDrill records attempts in its existing learning history; the MB Tracker keeps its own local `mb-tracker-v1` mastery levels and `mb-exam` date. A score never changes a tracker level automatically.

The regression tests validate all 117 tracker entries, mapping targets against the curriculum and question manifest, Study/Exam mode routing, the cached mapping file, continued separation of tracker mastery from practice attempts, and contextual visibility of the floating Back to top control.

## Current release

- DxDrill shell version: 16.06
- Standalone tracker file: `mb-tracker/mb-tracker.html`
- Topic mapping: `mb-tracker/topic-practice-map.js` (draft mapping)
- Mastery progress sync: not implemented


## Validation snapshot

The GitHub Actions run for the completed tracker-launch changes executed 116 Node tests: **94 passed and 22 failed**. All MB Tracker-specific tests passed, including the 117-topic crosswalk validation, standalone tracker integrity, offline navigation/cache coverage, all 117 mapped practice targets, and Study/Exam deep-link routing. The remaining failures are existing question-bank/data-quality assertions across unrelated Biochemistry, Histology, Physiology terminology, Pharmacology, Pathology and selected MCQ-quality checks; they are not tracker-launch test failures. The full repository suite is therefore not green and should not be represented as such.

