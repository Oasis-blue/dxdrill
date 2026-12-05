# MB Tracker Anatomy — tracker-topic coverage audit

**Audit date:** 5 December 2026  
**Scope:** all 54 Anatomy topics in the MB Tracker crosswalk, checked against the actual MCQ bank subtopic labels in the mapped DxDrill files. This is a topic-level inventory, not answer-key verification or proof that a learner is exam-ready.

## What this audit establishes

Every tracker topic has a mapped bank in the manifest, but bank presence is not the same as coverage. This pass inspected the question records and their `sub` labels in all 32 mapped question-bank files. The labels provide evidence that a subject area is represented; they do not guarantee that every detail in a tracker topic is tested, that questions are evenly distributed, or that the answers have been academically verified.

The six regional gross-anatomy banks alone contain 2,046 questions. General anatomy, histology, embryology and genetics banks add further content. As noted in the initial audit, none of the six regional gross-anatomy banks was marked `verified: true` in the inspected snapshot.

## Topic-by-topic findings

Status meanings:
- **Evidence present:** one or more clear subtopic labels support the core of the tracker topic; this is not a claim of complete coverage.
- **Partial:** the mapped banks cover identifiable parts, but a named component is absent, sparse or not explicit in the labels.
- **Thin / needs review:** the bank has related content, but the tracker topic is broad or a key named component has only weak label-level evidence.

| # | Tracker topic | Status | Evidence from actual bank labels | Important limitation / next action |
|---:|---|---|---|---|
| 1 | Anatomical terms, planes & movements | Evidence present | 77 MCQs in `ga-anatomical-position-and-terminology`; labels include anatomical position, planes, directional terms, relationship, comparison, movement and clinical orientation | Strong direct label alignment; still requires answer/explanation review |
| 2 | Skin, muscle, cartilage, bone & joints | Evidence present | General anatomy banks cover skin/fascia (60), muscles (61), bones/joints (90); histology banks cover connective tissue (59) and muscle tissue (56) | Broad combined topic; learners should be able to practise each component separately |
| 3 | Nerves, vessels & lymphatics | Partial | 100 MCQs in `ga-nerves-and-blood-vessels`; explicit label for lymphatic vessels (7), alongside nerves, vessels, capillaries and anastomoses | Lymphatics are a smaller slice; consider more focused lymphatic questions and practical identification |
| 4 | Histology: techniques & epithelia | Partial | 50 epithelial histology MCQs with classification, surface specialisations, junctions, basement membrane and glandular epithelium | Histological techniques are not explicitly represented in this bank; needs a separate study resource or questions |
| 5 | Histology: connective, muscle, bone, nervous tissue | Evidence present | Connective tissue 59, muscle tissue 56, nervous tissue 33; labels explicitly include cartilage, bone, skeletal/cardiac/smooth muscle, neurons, glia and myelin | Broad combined topic; bone is within connective tissue; make component-specific practice sets |
| 6 | Osteology of the upper limb | Evidence present | Upper-limb bank includes 51 questions labelled bones of upper limb, plus shoulder/arm and forearm/hand osteology labels | Label coverage is present; check bone-by-bone distribution and image-based identification |
| 7 | Pectoral & scapular region, rotator cuff | Evidence present | Labels include pectoral region, pectoral/scapular/deltoid regions, scapular region/shoulder and shoulder/rotator cuff | Ensure rotator-cuff muscles and actions are adequately represented, not just regional anatomy |
| 8 | Breast, axilla & lymph drainage | Partial | Direct stem hits include breast lymph drainage (gr-upper-limb-010), lateral breast drainage to axillary nodes (gr-upper-limb-158), lateral breast arterial supply (gr-upper-limb-288), and axillary node biopsy (gr-upper-limb-296) | There is some direct breast/lymph coverage, but only a small set of focused breast stems; expand if the full syllabus expects more clinical breast anatomy |
| 9 | Brachial plexus & its injuries | Evidence present | Axilla/brachial plexus (26), brachial plexus/peripheral nerves (15), plus nerve and clinical labels | Explicit plexus coverage is present; ensure injury patterns and lesion localisation are represented in questions |
| 10 | Arm, elbow, forearm & cubital fossa | Evidence present | Labels include arm/cubital fossa, forearm compartments, cubital-fossa boundaries/contents/applied anatomy, elbow articulations and forearm muscles | Good regional label spread; test relations, contents and clinical applications separately |
| 11 | Hand, carpal tunnel & palmar spaces | Evidence present | Labels include wrist/hand, hand, intrinsic hand muscles, spaces of hand, synovial sheaths, carpal landmarks and palmar arch | Check carpal tunnel and individual palmar spaces are directly tested, not only general hand anatomy |
| 12 | Nerve injuries & clinical anatomy (claw hand, Colles) | Thin / needs review | Clinical/applied anatomy labels and a Colles fracture label are present; upper-limb nerve and plexus content is available | Named injury syndromes need an explicit question-level check; Colles appears sparsely by label |
| 13 | Osteology of the lower limb | Evidence present | Lower-limb bank includes hip/thigh osteology (12) and leg/foot osteology (7) | Confirm all named bones and landmarks are tested, including image recognition |
| 14 | Hip joint & neck of femur fractures | Partial | Hip joint (7), hip joint/clinical anatomy (4), and hip/gluteal-region labels | Neck-of-femur fracture is not a prominent separate label; verify fracture classification, blood supply and complications in actual stems |
| 15 | Gluteal region & safe injection site | Partial | Gluteal region (21), gluteal nerve supply, sciatic nerve and related clinical labels | Safe injection site is not explicit as a distinct label; add focused clinical questions if absent on stem inspection |
| 16 | Femoral triangle, sheath & hernia | Evidence present | Femoral triangle (11), femoral triangle/sheath (3), femoral sheath (6), femoral canal (6), femoral hernia (1), femoral ring (3) | Hernia-specific questions are fewer than regional anatomy questions; check femoral vs inguinal differentiation |
| 17 | Knee joint ligaments & menisci | Evidence present | Knee ligaments (8), menisci (2), stability, capsule, movements, blood supply and clinical anatomy labels | Menisci are a smaller labelled subset; check ligament tests and injury mechanisms |
| 18 | Thigh compartments & popliteal fossa | Evidence present | Medial thigh muscles (16), posterior thigh/hamstrings, anterior thigh, popliteal fossa/vessels and leg compartments labels | Popliteal-fossa content appears in a small number of specific labels; verify boundaries and contents |
| 19 | Leg, ankle, foot & arches | Evidence present | Leg compartments (22), foot/arches (9), ankle joint, tarsal tunnel, plantar fascia and ankle/foot nerves | Confirm individual foot muscles, arches and neurovascular structures have adequate question depth |
| 20 | Sciatic nerve & foot drop | Partial | Sciatic nerve (9), sciatic nerve clinical (3), gluteal/sciatic labels and lower-limb nerve content | Foot drop is not a prominent distinct label; check common fibular nerve lesion and differential localisation |
| 21 | Gametogenesis, ovulation & fertilisation | Evidence present | 125 embryology MCQs; labels include gametes/ovulation, oogenesis, spermatogenesis, fertilisation and ovarian/endometrial cycles | Ovulation and cycle physiology have fewer explicit labels than fertilisation; ensure all tracker components are represented |
| 22 | Weeks 1–3: implantation, gastrulation, neurulation | Evidence present | 109 pre-embryonic MCQs; implantation/blastocyst, week 2 bilaminar disc, week 3 gastrulation, notochord and neurulation labels | Good week-level label alignment; review balance across weeks and clinical correlations |
| 23 | Weeks 4–8: folding & germ layer derivatives | Evidence present | 92 embryonic-period MCQs; embryonic folding, ectoderm/mesoderm/endoderm derivatives and week-by-week development labels | Confirm derivatives are tested systematically by germ layer and organ system |
| 24 | Limbs, placenta & twinning | Partial | Limb development/ossification bank (65) and twinning/teratology bank (47); multiple stems test chorionic/amnionic arrangements, placental vascular anastomoses and twin-to-twin transfusion syndrome | Placental relationships in twin gestation are represented (e.g. emb-factors-twinning-026, -033, -035, -040, -041); general placental development/structure still needs separate verification |
| 25 | Elementary genetics & non-disjunction | Evidence present | Cell division 33, inheritance 29, genetic disorders 35 and DNA/chromosomes 62; explicit nondisjunction label | Non-disjunction is a narrow labelled subset; check meiosis error mechanisms and resulting karyotypes |
| 26 | Thoracic cage & intercostal spaces | Evidence present | Thoracic cage/ribs (45), thoracic wall, intercostal muscles (15), nerves, arteries, veins and lymphatics labels | Good explicit regional coverage; check spaces, neurovascular plane and applied anatomy |
| 27 | Pleura, lungs & bronchial tree | Evidence present | Pleura/lungs (41), lung segments, trachea/bronchi, bronchopulmonary segments and respiratory relations labels | Ensure bronchial tree branching and bronchopulmonary segments have adequate depth |
| 28 | Mediastinum, pericardium & heart | Evidence present | Mediastinum, great vessels, pericardium/heart and posterior mediastinum labels | Check mediastinal subdivisions and pericardial sinuses are directly represented |
| 29 | Coronary circulation & myocardial infarction | Partial | Coronary circulation/conduction (16); GRTH-29 explicitly asks about the region at risk in acute LAD occlusion/infarction; GRTH-209 tests the internal thoracic artery bypass graft | MI is present in at least one direct clinical stem, but the bank needs more varied infarct-territory and ECG/clinical correlation questions if the tracker intends broad MI coverage |
| 30 | Azygos system, thoracic duct & diaphragm | Partial | Azygos system has multiple direct stems (including GRTH-176 to -181); thoracic duct is directly tested in GRTH-50 and GRTH-72; diaphragm has 45 labelled questions | Thoracic duct has only two direct stems in this bank; consider adding focused course, tributaries and drainage questions if needed |
| 31 | Heart & respiratory embryology | Evidence present | Cardiovascular embryology (55) and respiratory embryology (59); labels include cardiac looping/septation, aortic arches, lung bud, airway branching and lung maturation | Broad combined topic; provide separate heart and respiratory embryology practice routes |
| 32 | Abdominal wall, inguinal canal & hernias | Evidence present | Anterior abdominal wall (36), inguinal region, inguinal canal and hernia-related labels | Check direct coverage of inguinal canal layers, deep/superficial rings and hernia types |
| 33 | Peritoneum, lesser sac & portocaval anastomoses | Partial | Peritoneum/mesenteries (23); lesser sac is directly tested in APP-201; portosystemic connections appear in APP-12, APP-44, APP-211 and APP-217 | Both components exist, but the lesser-sac evidence is one direct stem and portosystemic coverage remains a small focused set |
| 34 | Stomach, duodenum, intestines & appendix | Evidence present | Stomach/duodenum (12), jejunum/ileum/colon (20), GI tract, appendix and gut-development labels | Appendix-specific gross anatomy is not a large separate labelled set; verify vascular supply and clinical anatomy |
| 35 | Liver, biliary tree, pancreas & spleen | Evidence present | Explicit liver/biliary/pancreas/spleen labels, including pancreas (29), spleen (23), liver, gallbladder, biliary ducts and portal system | Good breadth; ensure integrated relations, segments, ducts and blood supply are tested |
| 36 | Kidneys, aorta, IVC & posterior wall | Partial | Kidney/ureter/suprarenal labels plus posterior-wall content; direct aorta stems include APP-24, -56, -57, -97, -228, -238, -279 and -280; direct IVC stems include APP-35, -48, -53 and -232 | The vessels are represented, but their coverage is dispersed across several subtopics; check branch/tributary systems and posterior relations as a coherent learner set |
| 37 | GI & urinary embryology and histology | Evidence present | Digestive histology 51, urinary histology 67, digestive embryology 78 and genitourinary embryology 71 | Large multi-bank topic; split the learner's practice choices into GI histology, urinary histology, GI embryology and GU embryology |
| 38 | Pelvic bones & male/female differences | Partial | Pelvic osteology/walls (8), pelvic girdle (7); APP-150 directly tests a typical female-versus-male pelvic feature | Only one clearly identified direct comparison stem in the initial exact search; expand sex-difference comparisons if syllabus depth requires it |
| 39 | Pelvic floor & perineum | Evidence present | Pelvic floor/fascia, perineum, urogenital/anal triangles, perineal pouches, muscles and neurovascular supply labels; pudendal block is directly tested in APP-116 | The bank includes a direct clinical pudendal-block stem; check pelvic diaphragm and levator ani subdivisions individually |
| 40 | Urethra injury, prostate & bladder | Partial | Urinary bladder (12), male pelvic viscera, prostate/urethra/reproductive ducts; APP-151 directly asks about bladder and urethral injuries in pelvic fractures, with an explanation covering warning signs and retrograde urethrography | Direct trauma coverage exists, but the injury-pattern question count is limited; check posterior/anterior urethral injury patterns and catheterisation precautions |
| 41 | Rectum, anal canal, uterus & ovaries | Evidence present | Rectum/anal canal labels, uterus/supporting ligaments, ovaries/uterine tubes and female pelvic viscera | Ensure rectal relations and uterine/ovarian supports are separately assessed |
| 42 | Pelvic vessels, nerves & pudendal block | Partial | Pelvic vessels/nerves (13), pelvic arteries/veins, autonomic nerves and perineal neurovascular supply labels | Pudendal block is not explicit as a separate label; needs a focused applied-anatomy check |
| 43 | Scalp, skull foramina, neck triangles & fascia | Evidence present | Skull/foramina (11), scalp/face (6), neck triangles/fascia (8), root of neck and carotid sheath labels | Ensure foramina contents and scalp layers are assessed beyond recognition-level recall |
| 44 | Pharyngeal apparatus | Evidence present | 30 MCQs in `se-pharyngeal-apparatus`; explicit arches, pouches, clefts, face, palate, tongue and thyroid development labels | Strong direct label alignment; review derivatives and nerve/muscle relationships |
| 45 | Tongue, thyroid, salivary glands, pharynx & larynx | Partial | Tongue-related stems include gr-head-face-and-neck-026 to -032, -058, -065 and -070; parotid-specific stems include -010 and -011; thyroid and larynx have dedicated labels | No direct stem was found for submandibular/sublingual gland anatomy or their ducts in this mapped bank; this is a genuine candidate gap for targeted additions |
| 46 | Carotid system, orbit, eye & ear | Partial | Head/neck stems include carotid bifurcation (gr-head-face-and-neck-017), carotid sheath (018, 067, 068), cavernous sinus/internal carotid relationship (048), and orbit/ear labels | Carotid coverage is present but compact; this combined tracker topic should be split into carotid, orbit/eye and ear practice options |
| 47 | Nose, paranasal sinuses & TMJ | Partial | Nose/paranasal sinus/orbit/ear labels and nasal cavity/sinus stems; TMJ has one direct stem, gr-head-face-and-neck-084, testing the mandibular fossa | TMJ coverage is only one directly identified stem; consider adding joint surfaces, disc, ligaments, movements and clinical correlations |
| 48 | Back, meninges, CSF & lumbar puncture | Partial | Meninges/dural sinuses (5), ventricles/CSF (3), direct lumbar-puncture stems NEURO-50 and NEURO-52, and spinal meninges/anaesthesia NEURO-55; a separate living-anatomy bank contains back surface landmarks | Lumbar puncture and CSF are represented; intrinsic back muscles and vertebral landmarks still need a dedicated check/resource |
| 49 | Spinal cord & tracts | Evidence present | 12 MCQs explicitly labelled spinal cord and ascending/descending tracts, plus spinal cord blood supply and autonomic pathways | Check named ascending/descending tracts and lesion syndromes individually |
| 50 | Brainstem & cranial nerve nuclei | Evidence present | Brainstem/cranial nerve nuclei (6), plus individual cranial nerve banks across CN I–XII | Ensure nuclei, exits, functional components and lesion findings are connected |
| 51 | Cerebellum | Evidence present | 4 MCQs explicitly labelled cerebellum (NEURO-23 to -26), covering peduncle inputs/outputs, Purkinje-cell output and ipsilateral lesion signs | The explicit set is small; expand lobes, functional divisions, connections, blood supply and lesion patterns |
| 52 | Cerebrum, thalamus, basal ganglia & limbic system | Evidence present | Cortex/functional areas (5), diencephalon/thalamus (4), basal ganglia/internal capsule (5), limbic system (2); NEURO-41 and -42 test hippocampal output and Papez circuit | Limbic-system coverage is particularly thin; expand integrated pathways and lesion applications |
| 53 | Circle of Willis & stroke syndromes | Partial | Cerebral blood supply/Circle of Willis (6), clinical neuroanatomy/herniation (2); NEURO-45 tests an ACA-territory deficit and NEURO-46 a PCA-stroke visual deficit | Stroke is represented in at least two territory-based stems; expand MCA territory, lacunar syndromes and Circle of Willis collateral anatomy |
| 54 | Medical genetics & chromosomal aberrations | Evidence present | DNA/chromosomes (62), common genetic disorders (35), counselling (25); explicit karyotype, cytogenetics and chromosomal abnormality labels | Ensure clinical interpretation, pedigree/karyotype and counselling ethics can be practised separately |

## Learner-facing practice design implied by the audit

The intended integration is **not** a one-way button that marks tracker topics as complete. It should expose useful learner choices:

1. **Study / review:** open the relevant DxDrill topic material, explanations, terminology or visual resources where available.
2. **Practise:** serve questions from the selected topic or its explicitly mapped subtopics, with explanations and retry/review.
3. **Test yourself:** create a separate assessment session with a defined question count, mixed difficulty and no immediate answer reveal until submission. Where the topic is only partially covered, label the test as a partial-coverage test.
4. **Review results:** show score, missed concepts, subtopic performance and suggested next practice.
5. **Update tracker mastery:** let the learner decide whether the session justifies changing their own mastery level. Do not automatically promote a topic to Exam-ready based on one quiz.

### Recommended interaction from a tracker topic

- Topic detail panel: topic scope, mapped DxDrill areas and a transparent coverage note.
- Actions: **Study**, **Practise**, **Test yourself**.
- Practice settings: allow the learner to choose question count and difficulty; default to a sensible mixed set.
- Test settings: allow a timed or untimed test and withhold explanations until submission.
- Results: provide question review and subtopic-level feedback.
- Mastery: offer an explicit, separate “Update my tracker status” action.

For multi-bank topics (for example GI/urinary embryology and histology), expose separate subtopic choices rather than mixing everything without warning. For partial topics, do not present the mapped bank as full coverage.

## Gaps and follow-up work

The topic-level review flags the following priority gaps for targeted work:
- Breast and axillary lymph drainage
- Histological techniques
- Placenta
- Thoracic duct
- Myocardial infarction and coronary clinical anatomy
- Lesser sac and portosystemic anastomoses
- Aorta and IVC relations
- Pelvic sex differences and pudendal block
- Urethral injuries
- Salivary glands and tongue
- Carotid system, TMJ
- Back and lumbar puncture
- Cerebellum and limbic system depth
- Stroke syndromes

These are **label-level gaps or weak spots**, not proof that no relevant question exists. Before adding questions, inspect the stems and explanations in the relevant banks to avoid duplicating existing content under a different subtopic label.

## Important limitations

- This audit inspects mapped question banks and subtopic labels; it does not verify every MCQ answer or explanation.
- Several banks use multiple labels for closely related subtopics. Counts should not be added across overlapping labels as if they were independent syllabus topics.
- The crosswalk is still draft-only. No progress sync or automatic mastery promotion is implemented.
- A tracker tick should represent the learner's judgement, not the presence of a bank or a completed quiz.

## Next implementation sequence

1. Inspect the flagged subtopics against individual question stems to confirm true gaps versus naming differences.
2. Review and validate questions before adding any new items.
3. Build a topic-level launcher that supports Study, Practise and Test yourself.
4. Implement test settings, results and subtopic feedback.
5. Keep mastery updates explicit and separate from the practice/test score.


## Stem-level spot-check addendum

A follow-up exact-stem search corrected several first-pass interpretations:

- **Breast and axillary drainage:** direct stems exist for mammary lymph drainage and axillary node groups (including `gr-upper-limb-010`, `-158`, `-295`, `-296`). This is more than the original label count suggested, but remains a small focused breast set.
- **Placenta:** placental arrangements and vascular connections in twin gestations are tested (for example `emb-factors-twinning-026`, `-033`, `-035`, `-040`, `-041`). This does not establish broad placental development/structure coverage.
- **Thoracic duct and azygos system:** thoracic duct is directly tested in `GRTH-50` and `GRTH-72`; azygos/hemiazygos anatomy has multiple stems including `GRTH-176` to `-181`.
- **Myocardial infarction:** `GRTH-29` directly tests the region at risk in acute LAD occlusion/infarction. This corrects the earlier claim that no MI-specific clinical stem was identified.
- **Lesser sac and portosystemic connections:** `APP-201` directly tests a posterior gastric ulcer/lesser-sac relationship; `APP-12`, `-44`, `-211` and `-217` test portosystemic connections.
- **Aorta and IVC:** both are represented in direct stems, including aortic origins/bifurcation and IVC relations/diaphragmatic passage. The issue is coherent coverage and depth, not complete absence.
- **Pudendal block:** `APP-116` directly tests the ischial-spine landmark for a transvaginal pudendal nerve block.
- **Carotid system:** direct stems test carotid bifurcation and carotid sheath relations (`gr-head-face-and-neck-017`, `-018`, `-067`, `-068`).
- **TMJ:** one direct stem (`gr-head-face-and-neck-084`) identifies the mandibular fossa; this is not a full joint assessment.
- **Lumbar puncture:** direct stems `NEURO-50` and `NEURO-52` address risk and lumbar-cistern contents; `NEURO-55` covers caudal epidural access.
- **Cerebellum, limbic system and stroke:** cerebellar stems `NEURO-23` to `-26`, limbic stems `NEURO-41` and `-42`, and stroke-territory stems `NEURO-45` and `-46` confirm some direct content, while depth remains limited.

The search is a targeted spot check, not a full semantic review. It used question stems and selected text fields; incidental keyword hits in options/explanations were not counted as proof of a dedicated question. The topic status remains conservative where only one or two direct stems were identified.


### Further exact-stem checks

- **Urethral injury:** `APP-151` directly asks which pair of structures are commonly injured in pelvic fractures. Its explanation explicitly identifies bladder and urethral injury, warning signs and retrograde urethrography. This is evidence of coverage, though one stem does not provide broad trauma-pattern depth.
- **Pelvic sex differences:** `APP-150` directly compares a typical female pelvic feature; it is a valid direct item, but only one clear comparison stem was found in this spot check.
- **Pudendal block:** `APP-116` directly tests the ischial spine landmark for a transvaginal pudendal block.
- **Salivary glands:** the head/neck bank has two direct parotid questions (`gr-head-face-and-neck-010`, `-011`) and one reference to the submandibular ganglion (`-013`), but no direct question stem mentioning the submandibular or sublingual glands or their ducts. Those remain a concrete candidate gap.
- **Lesser sac:** `APP-201` directly tests the splenic artery's relation to the posterior stomach/lesser-sac region.
