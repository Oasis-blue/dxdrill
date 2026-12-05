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

## Current release

- DxDrill shell version: 16.04
- Standalone tracker file: `mb-tracker/mb-tracker.html`
- Progress sync: not implemented
