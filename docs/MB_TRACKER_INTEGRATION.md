# MB Exam Tracker integration

## Current state

The original standalone tracker is preserved at `mb-tracker/mb-tracker.html`. It remains a self-contained HTML/CSS/JavaScript application and is linked from the DxDrill desktop navigation, mobile More menu and footer. The service worker includes it in the offline app shell.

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
| Physiology | 33 | 17 | 48 | 33/33 |
| Biochemistry | 30 | 18 | 15 | 30/30 |

Files:
- `mb-tracker/topic-crosswalk-anatomy.draft.json`
- `mb-tracker/topic-crosswalk-physiology.draft.json`
- `mb-tracker/topic-crosswalk-biochemistry.draft.json`

These are draft mappings, not approved sync rules. They distinguish direct, broad, multi-topic, partial-coverage and cross-subject relationships. Cross-subject mappings are explicit where the tracker classifies a topic differently from DxDrill's curriculum (for example, genetics/biotechnology in the Physiology tracker section and cell organelles in the Biochemistry section).

Manifest checks show that every mapped target currently has an MCQ bank. This only confirms bank-file presence; it does not prove that every subtopic in a tracker entry is adequately represented or that question quality is sufficient. Scope caveats include autonomic physiology, EMG, diabetes, eicosanoids/NSAIDs, drug–nutrient interactions, tropical/forensic biochemistry, lymphatics, histological techniques, placental detail and several clinical crossovers. These require question-level review.

The regression test checks all 117 rows against the original tracker, validates every target ID against the curriculum, checks MCQ/terminology bank flags against the manifest, and ensures the files remain explicitly draft-only. No mastery progress is synchronized.

## Current release

- DxDrill shell version: 16.04
- Standalone tracker file: `mb-tracker/mb-tracker.html`
- Progress sync: not implemented
