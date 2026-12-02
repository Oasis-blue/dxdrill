# Guyton & Hall Physiology Review (Second Edition) — DxDrill reconciliation

- Source: *Guyton & Hall Physiology Review*, 2nd edition, John E. Hall, 2011.
- Library source: `Physiology MCQs Book (1)(1).pdf`
- Length: 433 PDF pages.
- Extraction: text extraction completed; 15 units and approximately 1,106 numbered question-stem starts detected. Some case-based questions share stems or use grouped question ranges, so this count is a structural count rather than a verified count of independent questions.
- Scope: physiology banks only. Existing curriculum and topic IDs are retained.

## Unit-to-curriculum routing

| Source unit | Source subject | Existing DxDrill topic routing |
|---|---|---|
| I | Cell and general physiology | `pg-cell-physiology-and-membrane-transport`, `pg-homeostasis` |
| II | Membrane physiology, nerve and muscle | `pg-cell-physiology-and-membrane-transport`, `pl-excitable-tissues-and-action-potentials`, `pl-synapses-and-neurotransmitters`, `phys-muscle` |
| III | The heart | `pc-cardiac-muscle-and-the-cardiac-cycle`, `pc-ecg`, `pc-cardiac-output` |
| IV | The circulation | `pc-arterial-pressure-and-peripheral-resistance`, `pc-special-circulations`, `pc-control-of-cardiovascular-function` |
| V | Body fluids and kidneys | `pb-fluid-compartments`, `pn-fluid-and-electrolyte-balance`, `phys-renal-structure`, `phys-urine-formation`, `phys-urine-concentration`, `phys-renal-acidbase`, `phys-renal-tests-failure`, `phys-micturition`, `phys-dialysis-diuretics`, `phys-renal-endocrine` |
| VI | Blood cells, immunity and coagulation | `pb-red-blood-cells`, `pb-white-blood-cells-and-immunity`, `pb-platelets-and-haemostasis`, `pb-blood-groups` |
| VII | Respiration | `pr-mechanics-of-breathing`, `pr-transport-of-respiratory-gases`, `pr-pulmonary-function-tests`, `pr-control-of-respiration` |
| VIII | Aviation, space and deep-sea diving | `pr-hypoxia-and-special-environments` |
| IX | General principles and sensory physiology | `pl-excitable-tissues-and-action-potentials`, `pl-synapses-and-neurotransmitters`, `pl-receptors-and-reflexes` |
| X | Special senses | `pl-special-senses` |
| XI | Motor and integrative neurophysiology | `pl-spinal-cord-brain-stem-cerebellum-and-basal-gang`, `pl-control-of-posture-and-movement`, `pl-cerebrum-eeg-sleep-and-higher-functions` |
| XII | Gastrointestinal physiology | `pi-motor-functions-of-the-gi-tract`, `pi-digestion-and-absorption`, `pi-accessory-organs` |
| XIII | Metabolism and temperature regulation | `pi-diets-bmr-and-malnutrition`, `phys-temperature`, plus relevant existing metabolic/endocrine topics |
| XIV | Endocrinology and reproduction | `pe-hypothalamus-and-pituitary`, `pe-adrenal-glands`, `pe-pancreas`, `pe-gonadal-hormones`, `pe-other-hormones`, `pp-puberty`, `pp-male-reproductive-system`, `pp-female-reproductive-system-and-ovarian-cycle`, `pp-pregnancy-and-parturition`, `pp-contraception` |
| XV | Sports physiology | Existing muscle, cardiovascular, respiratory and metabolic topics as appropriate; no new curriculum topic created. |

## First remediation batch committed

Fifteen original, source-informed MCQs were added to underpopulated existing topics:

- `pb-platelets-and-haemostasis`: 3 additions (bank total 5)
- `pb-blood-groups`: 3 additions (bank total 5)
- `pe-hypothalamus-and-pituitary`: 3 additions (bank total 5)
- `pe-adrenal-glands`: 3 additions (bank total 5)
- `pe-pancreas`: 3 additions (bank total 7)

All 15 additions are marked `verified:false` and require academic review. The additions use existing topic IDs and sequential IDs; no curriculum topic was created or renamed.

## Validation performed

- Re-fetched all five modified files from `main`.
- JSON parsing succeeded for all five files.
- IDs are unique within each modified file.
- The 15 new questions are unverified, as intended.
- No source question text or answer-key passage was copied verbatim.

## Second remediation batch committed

A further 27 original, source-informed MCQs were added across nine existing topics:

- `pi-digestion-and-absorption`: +3 (total 13)
- `pi-accessory-organs`: +3 (total 12)
- `pi-diets-bmr-and-malnutrition`: +3 (total 5)
- `pe-gonadal-hormones`: +3 (total 5)
- `pe-other-hormones`: +3 (total 5)
- `pp-male-reproductive-system`: +3 (total 5)
- `pp-female-reproductive-system-and-ovarian-cycle`: +3 (total 5)
- `pp-pregnancy-and-parturition`: +3 (total 5)
- `pp-contraception`: +3 (total 5)

Nine original true/false sets (three statements each) were also added to the existing `tf-core-expansion.json` bank for those same physiology topics. The T/F bank now contains 539 sets, up from 530. All 27 MCQs and all nine T/F sets are marked unverified/draft-unverified for academic review.

## Second-batch validation

- Re-fetched all ten modified files from `main`.
- JSON parsing succeeded for every file.
- IDs are unique within each file.
- MCQ answer indices and option arrays passed structural checks.
- No curriculum topic was created, renamed, or remapped.

## Remaining work — not yet complete

This is a progress checkpoint, not a claim that all 1,106 stem starts have been reconciled. The full item-by-item audit against both MCQ and true/false banks remains to be completed across all 15 units. Further additions should follow only after matching individual source items to existing coverage and identifying genuine gaps. The printed source answer key has not been independently validated.

## T/F format correction — 27 November 2026

A follow-up check against `tf-checker.html`, `docs/tf-master-prompt.md` and the README identified that the nine newly added T/F stems initially had only three statements each. This did not meet DxDrill's required format of four or five statements per stem. The nine stems were corrected by adding one independently judged, explained statement to each. Their references were replaced with direct HTTPS source URLs. All nine remain `verified:false` / `draft-unverified`.

The corrected T/F bank was re-fetched from `main` and parsed successfully. Each of the nine corrected stems now has exactly four statements, mixed True/False keys, statement-specific explanations, and HTTPS references. The T/F bank remains at 539 stems. This is a structural validation; medical accuracy and source-to-claim support still require academic review, and the full 15-unit source reconciliation remains incomplete.


## Unit I reconciliation checkpoint — 1 December 2026

The source PDF was inspected directly (PDF pages 8–11). Unit I contains 18 numbered MCQs plus two grouped matching exercises (questions 6–8 and 9–11). The source items were checked against the existing cell-physiology and homeostasis MCQ banks and the shared T/F bank before additions were made.

- Existing coverage identified: glycocalyx; mRNA function; phagocytic uptake and intracellular digestion; differential gene expression; regulatory RNA; several organelle functions; cholesterol and membrane fluidity; and baroreceptor/control-system gain principles.
- Four source-informed MCQs were added for genuine underrepresented learning points: degeneracy of the genetic code, proto-oncogene function, timing of DNA replication relative to mitosis, and the membrane-enclosed nucleus as a eukaryotic feature. IDs: pg-cell-physiology-and-membrane-transport-038 through -041.
- One four-statement T/F set was added to the existing physiology topic in tf-core-expansion.json: tf-pg-cell-source-003.
- All five additions are marked unverified/draft-unverified and require academic review. They are independently worded and do not reproduce the source question text.

This is a Unit I progress checkpoint, not a claim that all source items or both matching exercises have been fully reconciled. The remaining Unit I matching items and source answer explanations still need a complete item-level cross-check; the other 14 units remain outstanding. The printed answer key has not been independently validated.


### Unit I item-level reconciliation — continuation

The source answer key (PDF pages 11–14) was checked for all 18 numbered MCQs and both matching exercises. Source answer-key matches were confirmed as follows:

- MCQ 1 (glycocalyx): existing coverage in cell bank item 010.
- MCQ 2 (mRNA): existing coverage in item 028.
- MCQ 3 (actin in pinocytosis and phagocytosis): existing vesicular/endocytosis coverage; source distinction reviewed.
- MCQ 4 (cell-specific gene expression): existing coverage in item 030.
- MCQ 5 (microRNA mechanism): existing regulatory-RNA coverage in item 031.
- Matching 6–8: acid lipase A → lysosome (existing item 001); α-mannosidase II → Golgi (new item 042); immune-related cell-surface carbohydrate layer → glycocalyx (existing item 010).
- Matching 9–11: translation initiation → cytosol (new item 043); secreted-protein sorting/packaging → trans-Golgi network (new item 044); nuclear gene transcription → nucleus (new item 045).
- MCQ 12 (degeneracy of genetic code): new item 038.
- MCQ 13 (helicase is not directly involved in transcription): new item 046.
- MCQ 14 (proto-oncogene product): new item 039.
- MCQ 15 (DNA replication precedes mitosis): new item 040.
- MCQ 16 (cholesterol and membrane fluidity): existing item 009.
- MCQ 17 (nucleus distinguishes eukaryotes): new item 041.
- MCQ 18 (baroreceptor feedback gain): existing homeostasis item 011; source answer is −1.0.

Five additional independently worded MCQs were added for the specific gaps exposed by the matching exercises and MCQ 13: Golgi α-mannosidase II, cytosolic initiation of secretory-protein translation, trans-Golgi packaging, nuclear transcription, and the role of DNA helicase. IDs end in 042–046. All additions remain `verified:false`; they require academic review. The source key was used for source alignment, not treated as independent validation of the underlying physiology.

Unit I now has a documented item-level mapping for its 18 numbered MCQs and both grouped matching exercises. This is a completed first-pass reconciliation, not academic sign-off. The remaining 14 units are still outstanding.


## Unit II item-level reconciliation checkpoint — 1 December 2026

The Unit II source section (PDF pages 15–42) contains 67 numbered questions, including linked question groups 3–6, 26–27, 30–31, 32–34, 36–38, 40–42, 43–45, 49–50, 51–52 and 55–59. The printed answer explanations were reviewed through question 67. Matching was checked against the existing cell/membrane, excitable-tissue/action-potential, synapse, and muscle banks before adding content.

- Existing bank coverage accounts for the major concepts in the source: osmolarity and tonicity; Nernst and Goldman equations; resting potential and ionic driving force; voltage-gated Na+ and K+ channel phases; myelination and saltatory conduction; motor-unit recruitment and size principle; skeletal sarcomere bands, cross-bridge cycling, excitation–contraction coupling, tetanus and muscle fibre types; smooth-muscle calmodulin/MLCK regulation, latch state and calcium sensitisation; neuromuscular transmission; myasthenia gravis and Lambert–Eaton syndrome; and disuse atrophy.
- Specific reinforcement gaps addressed with original, independently worded items: transient red-cell shrinkage followed by volume recovery when exposed to permeant urea (cell bank item 047); the relation between myosin ATPase activity and maximal shortening velocity (muscle bank item mus-093); and a five-statement T/F synthesis covering permeant-solute volume shifts, osmolarity calculation, filament sliding and muscle shortening mechanics (tf-pg-membrane-muscle-source-001).
- Source question 35 contains an apparent answer-key inconsistency: the printed key labels option D, but its explanation states that chamber A has ten times the sodium concentration of chamber B, which corresponds to option A in the printed choices. This is flagged for academic review and has not been silently corrected in the bank.
- Diagram-dependent questions (including the membrane-potential points, transport curves, and length–tension traces) were mapped conceptually; their original diagrams are not reproduced as text-only items. No attempt was made to infer missing diagram labels where the figure itself is required.

The new additions remain unverified/draft-unverified. This is a first-pass Unit II reconciliation checkpoint, not academic sign-off; source answer-key accuracy and diagram interpretation still require independent review.


## Unit III item-level reconciliation checkpoint — 1 December 2026

The Unit III source section (PDF pages 43–71) contains 79 numbered questions. The source stems and answer explanations were reviewed, and coverage was cross-checked against the existing cardiac muscle/cardiac-cycle, ECG and cardiac-output MCQ banks and the shared T/F bank.

- Existing coverage was found for pressure-volume loops, stroke volume/ejection fraction, heart sounds, valve timing, cardiac action-potential phases, calcium-dependent cardiac contraction, SA/AV nodal electrophysiology, autonomic regulation, AV nodal delay, conduction-system hierarchy, ECG calibration and limb leads, Einthoven's law, QT/PR/QRS intervals, mean electrical axis, axis deviation, bundle branch block, myocardial infarction patterns, atrial fibrillation, AV blocks, premature beats, ventricular tachycardia/fibrillation, cardiac output and cardiac reserve.
- Two targeted MCQ reinforcements were added: the slow intrinsic escape rate of distal Purkinje pacemakers (cardiac-cycle bank item 047) and the AV dissociation pattern of complete heart block (ECG bank item 028).
- One five-statement T/F synthesis was added covering pacemaker hierarchy, AV nodal delay, refractory period and re-entry, atrial fibrillation and complete AV block (tf-pc-guyton-heart-source-001).
- Several source questions depend on ECG tracings, axis diagrams or pressure-volume figures. These were matched conceptually against existing banks; no missing figure details were guessed or reconstructed from text extraction alone.
- The source key was checked against the explanations, but the answer key has not been independently validated. Source items are not copied verbatim into DxDrill.

All additions remain unverified/draft-unverified and require academic review. This is a first-pass Unit III reconciliation checkpoint, not academic sign-off.

## Unit II — Membrane physiology, nerve and muscle: first reconciliation checkpoint (1 December 2026)

The 433-page Guyton & Hall Physiology Review, 2nd edition, was inspected directly for Unit II (printed questions 1–66; question pages 15–30, answer/explanation pages 31–42). This is a source-to-bank progress checkpoint, not a claim that every item has been fully adjudicated against every existing question.

### Existing coverage located

- Osmosis, tonicity, membrane transport, diffusion, active transport, Na⁺/K⁺-ATPase, GLUT4 and intestinal/renal Na⁺-glucose cotransport: pg-cell-physiology-and-membrane-transport.
- Resting membrane potential, Nernst/Goldman equations, action-potential phases, refractory periods, myelination and conduction: pl-excitable-tissues-and-action-potentials and selected pg-cell-physiology-and-membrane-transport items.
- Sarcomere structure, sliding-filament mechanism, excitation–contraction coupling, muscle twitch/tetanus, fibre types, length–tension/force–velocity relationships and muscle atrophy: phys-muscle.
- Neuromuscular transmission, myasthenia gravis, Lambert–Eaton syndrome, botulinum toxin and neuromuscular blockers: pl-synapses-and-neurotransmitters.
- Source items on sarcomere length–tension, diffusion, myasthenia gravis, Lambert–Eaton syndrome, myelination, muscle mechanics and transport were matched to existing concept coverage rather than duplicated as new questions.

### Genuine underrepresented calculations / clinical application added

Four independently worded MCQs have been added to existing topic files:

- pg-cell-physiology-and-membrane-transport-048: calculated osmolarity of a multi-solute solution.
- pg-cell-physiology-and-membrane-transport-049: effect of a tenfold reduction in extracellular K⁺ on E_K.
- pg-cell-physiology-and-membrane-transport-050: calculation of chloride equilibrium potential, including the anion sign.
- mus-094: malignant hyperthermia mechanism through dysregulated sarcoplasmic-reticulum Ca²⁺ release.

All four are marked verified:false; they are source-informed additions, not reproduced source questions, and require independent academic review before any verification status is changed.

### Known matching/overlap notes

- Source question 1 on red-cell volume in NaCl plus permeant urea is closely covered by existing pg-cell-physiology-and-membrane-transport-047; do not add a second near-duplicate.
- Source questions on simple/facilitated diffusion, GLUT4, Na⁺/K⁺-ATPase, Na⁺-coupled glucose transport, action-potential phases, myasthenia gravis and Lambert–Eaton syndrome have existing topic-level matches.
- Several source questions rely on diagrams or shared experimental data. A text-only stem match is insufficient to certify those items; diagrams and source answer explanations must be reviewed together before declaring exact item reconciliation complete.

### Validation and limitations

- The additions use existing canonical topic IDs and the established MCQ object shape.
- No existing answer keys or verification flags were changed.
- The calculations were independently checked: 15 mM NaCl + 5 mM KCl + 3 mM CaCl₂ gives 49 mOsm/L under ideal complete dissociation; a tenfold fall in extracellular K⁺ shifts E_K about 61 mV more negative at 37 °C; a tenfold extracellular-to-intracellular Cl⁻ ratio gives E_Cl about −61 mV.
- This checkpoint does not certify all 66 source answer-key entries or the medical accuracy of the existing bank. The remaining Guyton units and full question-by-question reconciliation remain outstanding.

## Unit III — The heart: first reconciliation checkpoint (1 December 2026)

Unit III was inspected directly in the same 433-page Guyton & Hall Physiology Review PDF. It contains 76 printed MCQs on pages 43–58, with answer/explanation material beginning on page 59. The initial crosswalk compared its topic groups with the current DxDrill cardiac-cycle, ECG, cardiac-output, arterial-pressure and cardiovascular-control banks.

### Existing bank coverage located

- Cardiac muscle and cardiac cycle: 47 MCQs in pc-cardiac-muscle-and-the-cardiac-cycle, including pacemaker activity, conduction, cycle timing, valve events, heart sounds, ventricular pressure-volume loops, ejection fraction, contractility and Frank–Starling responses.
- ECG: 28 MCQs in pc-ecg, including lead orientation, wave/segment interpretation, rate calculation, axis deviation, electrolyte changes, AV blocks, atrial fibrillation, WPW and myocardial infarction patterns.
- Cardiac output: 29 MCQs in pc-cardiac-output, including Fick principle, thermodilution, determinants of stroke volume, exercise, posture, pregnancy, shock and tamponade.
- Arterial pressure/peripheral resistance: 39 MCQs in pc-arterial-pressure-and-peripheral-resistance, including pulse pressure, arterial compliance, vascular resistance, coronary endothelial response and baroreceptor reflexes.
- Cardiovascular control: 36 MCQs in pc-control-of-cardiovascular-function, including medullary integration, baroreceptor sensitivity/resetting, Bezold–Jarisch reflex and exercise responses.

### Reconciliation decision

The main Unit III learning objectives already have broad representation across the five existing banks. No new MCQs were added in this checkpoint because the source items largely revisit those established objectives and the source includes many diagram-dependent ECG interpretations. Avoiding near-duplicates is preferable to inflating counts without adding a distinct learning objective.

### Remaining checks

- Complete item-by-item matching for all 76 source questions, especially the diagram-dependent ECG/axis/rhythm cases and their printed answer explanations.
- Check whether each source item is an exact match, concept match, partial match, genuinely missing objective or diagram-only interpretation task; do not treat topic-level coverage as proof of exact source reconciliation.
- Review the existing answer keys and explanations independently before changing any verified flag. The current inventory and this crosswalk do not establish that every existing answer is academically correct.

This is a first-pass coverage checkpoint only. No existing question, answer key, topic assignment or verification status was changed.


## Unit IV item-level reconciliation checkpoint — 2 December 2026

The Unit IV source section, The circulation, was inspected directly (PDF pages 72–102 for the 144 question stems and pages 102–122 for the answer explanations). The item set spans orthostatic/baroreceptor responses, local and humoral vascular control, microvascular exchange, pressure/flow relationships, venous return and cardiac function curves, coronary flow, heart failure, valvular disease, and shock.

### Existing DxDrill coverage mapped

The source was cross-checked against the existing cardiovascular banks before additions:

- **Arterial pressure, resistance and microcirculation:** pc-arterial-pressure-and-peripheral-resistance already covers Poiseuille relationships, resistance vessels, vascular parallel/series arrangements, pulse pressure/compliance, local metabolic control, myogenic autoregulation, endothelial mediators, baroreflexes, RAAS/ANP, renal pressure-natriuresis, renovascular hypertension, capillary Starling forces and permeability. This maps the main concepts in source questions 1–34, 37–69 and 130–144 where they concern vascular pressure, exchange or shock physiology.
- **Regional circulations:** pc-special-circulations covers coronary and cerebral flow, renal autoregulation, pulmonary circulation, splanchnic reservoirs, cutaneous and skeletal-muscle flow, fetal shunts, and clinical coronary/PDA/Cushing correlations. This maps source questions 10, 18, 34, 36, 39, and 84–98, among related items.
- **Cardiac output and venous return:** pc-cardiac-output covers Fick measurement, determinants of stroke volume, Guyton venous-return equations and curves, mean systemic filling pressure, venous return, exercise, posture, and pathological output states. This maps source questions 29, 50, 69–83 and 99–114.
- **Cardiovascular reflexes and shock:** pc-control-of-cardiovascular-function covers medullary control, baroreceptor and chemoreceptor reflexes, orthostasis, exercise, hemorrhage, anaphylaxis, septic shock and neurogenic hypotension. This maps source questions 1–4, 21–24, 27–30, 32, 53, 61–68, 82–84 and 130–144.

The mappings above are concept-family routing, not a claim that every source stem has a unique equivalent question in DxDrill. Diagram-dependent and multi-part source items still require a final one-by-one coverage judgement. No existing verified flags were changed.

### Targeted reinforcement additions

Two independently worded MCQs were added after the cross-check exposed narrower practice gaps:

- pc-arterial-pressure-and-peripheral-resistance-040: calculation combining Starling net filtration pressure and the capillary filtration coefficient.
- pc-cardiac-output-030: effect of opening the thorax on the cardiac function curve.

Both are verified:false and require academic review. Existing topic IDs were retained; no new curriculum topics were created.

### Source answer-key inconsistencies flagged

The printed source key/explanations contain at least two internal inconsistencies that must not be copied into DxDrill as authoritative answers:

1. **Question 17:** the stem doubles the pressure gradient (50 to 100 mmHg) and increases vessel diameter by 50%. The printed explanation calculates only the radius/diameter fourth-power factor (1.5^4 × 100 ≈ 506 mL/min) and ignores the doubled pressure gradient. Applying the full stated conditions gives approximately 1,013 mL/min, which is absent from the options. The source item is internally defective; no answer should be inferred from the printed key without correction.
2. **Question 107:** the printed key selects increased right atrial pressure, but its explanation says right atrial pressure decreases in acute unilateral right heart failure. The explanation contradicts the key and standard haemodynamics; the explanation should be flagged, not propagated.

The source answer key was used for reconciliation, not treated as independent academic verification. The full Unit IV source-to-bank review remains a first-pass audit checkpoint; it is not academic sign-off, and diagram-based items and every individual bank match still require final review.


## Unit V item-level reconciliation checkpoint — 2 December 2026

The Unit V source section, The body fluids and kidneys, was inspected directly (PDF pages 123–151 for 118 numbered questions and pages 151–171 for the printed answer explanations). The section includes shared-stem calculations, body-fluid compartment diagrams, nephron diagrams, renal clearance and transport calculations, potassium handling, renal endocrine control, acid-base interpretation, and renal disease scenarios.

### Existing DxDrill coverage mapped

The source was compared with the existing fluid and renal question banks before additions:

- **Body-fluid compartments and shifts:** pb-fluid-compartments and pn-fluid-and-electrolyte-balance cover total body water, ICF/ECF distribution, ionic composition, osmolality, isotonic/hypotonic/hypertonic fluid changes, Darrow-Yannet shifts, capillary Starling forces, edema, sodium balance, water balance, and clinical electrolyte disturbances. This covers the main concepts in source questions 3, 7–9, 17, 34–35, 39, 44, 57–58, 63, 72–74, 87, 102, and 110–111.
- **Renal structure, blood flow and filtration:** phys-renal-structure and phys-urine-formation cover nephron/JGA anatomy, renal circulation, autoregulation, GFR, Starling forces, afferent/efferent arteriolar effects, filtration fraction, and renal blood flow. This maps source questions 10, 14–18, 21, 23, 29–30, 37, 54, 65, 91, 97, 113 and 117–118.
- **Tubular transport, clearance and concentration:** phys-urine-formation and phys-urine-concentration cover filtered load, transport maximum, glucose handling, tubular reabsorption/secretion, urea, potassium, concentrating/diluting segments, countercurrent mechanisms, ADH, and diabetes insipidus. This maps source questions 1–2, 6, 11–13, 19, 22, 24–26, 32, 40–41, 45–50, 59–62, 68–71, 75, 77–78, 88–89, 95–96, 98, 100–101, 103–105, 109, 114 and 116.
- **Renal acid-base physiology:** phys-renal-acidbase covers buffers, renal H+ secretion, bicarbonate handling, ammonium and titratable acid, anion gap, and renal compensation. This maps source questions 4–5, 20, 31, 33, 52, 79–84, 106–108 and 112.
- **Renal hormones, failure and drugs:** phys-renal-endocrine, phys-renal-tests-failure, phys-dialysis-diuretics and pn-fluid-and-electrolyte-balance cover RAAS/aldosterone/ADH/ANP, renal function tests, renal failure, potassium and sodium disorders, and diuretic mechanisms. These support the clinical and integrated questions across the unit, including 14–16, 27–28, 36, 42–43, 46–49, 51, 53–56, 64, 76, 85–86, 90–94 and 115–118.

The mappings are concept-family crosswalks, not a claim that every source stem has a unique equivalent in DxDrill. Diagram-dependent questions 7–9, 59–62 and 110–111, as well as grouped laboratory and acid-base items, need a final visual/item-level check. No existing verified flags were changed.

### Targeted reinforcement additions

Two independently worded calculation questions were added for narrower applied practice:

- phys-urine-formation-073: calculate net renal tubular potassium reabsorption from filtered load and urinary excretion.
- phys-urine-concentration-049: calculate free-water clearance from urine flow and urine/plasma osmolality.

Both are verified:false and require academic review. Existing curriculum topic IDs were retained.

### Source answer-key review

The printed answer explanations for the numerical and clinical items sampled across the section were checked against their stated calculations and physiological mechanisms. No additional definite key-versus-explanation contradiction was confirmed in this first pass. This is not independent academic sign-off: diagram interpretation, source item quality and the remaining item-by-item answer audit still require review.


## Unit VI item-level reconciliation checkpoint — 2 December 2026

The Unit VI source section, Blood cells, immunity, and blood coagulation, was inspected directly (PDF pages 172–185 for 61 numbered questions and pages 185–192 for the printed answer explanations). It includes erythropoiesis and red-cell disorders, leukocyte trafficking and inflammation, innate/adaptive immunity, ABO/Rh compatibility, platelet transfusion, coagulation pathways, haemostatic tests and anticoagulant/thrombolytic drugs.

### Existing DxDrill coverage mapped

- **Red cells and erythropoiesis:** pb-red-blood-cells (38 items) already covers erythropoiesis/EPO, reticulocytes, red-cell indices, iron/B12/folate, haemoglobin, hemolysis, anemia and polycythemia. This maps the major concepts in source questions 1–17.
- **Leukocytes, inflammation and immunity:** pb-white-blood-cells-and-immunity (60 items) covers leukocyte classes, neutrophil adhesion/extravasation, phagocytosis, eosinophils, basophils/mast cells, macrophages, complement, MHC, T/B cells, antibodies, hypersensitivity and immunodeficiency. This maps source questions 18–39.
- **Blood groups and transfusion:** pb-blood-groups (5 items) covers ABO compatibility, Rh prophylaxis, inheritance, transfusion reactions and antigen systems. This covers the central concepts in source questions 40–49, although figure-based typing and platelet-product compatibility need separate review.
- **Platelets and coagulation:** pb-platelets-and-haemostasis (5 items before this batch) covers primary haemostasis, aspirin, vitamin K-dependent factors, mixing studies and fibrinolysis. Source questions 50–61 exposed narrower practice gaps in fibrin stabilisation and interpretation of routine coagulation screens.

### Targeted reinforcement additions

Two independently worded MCQs were added to pb-platelets-and-haemostasis:

- pb-platelets-and-haemostasis-006: factor XIII deficiency and unstable fibrin clot formation.
- pb-platelets-and-haemostasis-007: interpretation of prolonged aPTT with normal PT/bleeding time and correction on mixing.

Both are verified:false and require academic review. Existing curriculum topics and previously verified flags were not changed.

### Source answer-key inconsistencies flagged

1. **Question 27:** the printed key selects agranulocytosis, while the explanation concludes acute leukaemia. The stated differential count and total WBC also require clinical re-evaluation; neither the key nor explanation should be treated as definitive.
2. **Question 43:** the explanation repeats the anti-B reaction statement in both the positive and negative directions. The blood-typing figure and original assay need visual verification before relying on the rationale.
3. **Question 44:** the stem asks about platelet donor compatibility, but the explanation switches to compatibility of donor plasma. The rationale therefore does not directly support the selected option.
4. **Question 47:** the stem specifies an Rh-positive mother, but the explanation incorrectly describes an Rh-negative mother. The keyed conclusion that Rh-mediated HDN is not expected from this pairing is consistent with the stem; the explanation is not.

These are source-level flags, not silent corrections to DxDrill. The source answer explanations were reviewed for internal consistency but have not been independently certified. Figure-dependent questions 3–6, 9, 14, 42–43 and the complete question-to-bank matching still need final review.


## Unit VII item-level reconciliation checkpoint — 2 December 2026

The Unit VII source section, Respiration, was inspected directly (PDF pages 193–234 for 87 numbered questions and pages 234–247 for the printed answer explanations). It spans respiratory mechanics, lung compliance and surfactant, volumes/capacities, ventilation and dead space, pulmonary circulation, diffusion and V/Q relationships, oxygen and carbon dioxide transport, respiratory control, and spirometric patterns.

### Existing DxDrill coverage mapped

- **Respiratory mechanics:** pr-mechanics-of-breathing (38 items) covers respiratory muscles, pleural/alveolar pressures, compliance, hysteresis, surfactant, airway resistance, lung volumes, dead space, pneumothorax and obstructive/restrictive mechanics. This maps source questions 1–21, 30, 71–75 and 79–87.
- **Pulmonary circulation:** pc-special-circulations covers pulmonary pressures/resistance, hypoxic pulmonary vasoconstriction, lung-volume effects and exercise-related reduction in pulmonary vascular resistance. This maps source questions 22–30 and 35, with related clinical items.
- **Gas diffusion, V/Q and gas transport:** pr-transport-of-respiratory-gases (30 items before this batch) covers inspired/alveolar gas equations, Fick diffusion, perfusion- versus diffusion-limited transfer, oxygen content and dissociation curves, CO2 transport, chloride shift, shunt and V/Q extremes, anemia, CO poisoning and exertional gas exchange. This maps source questions 32–58 and 63, with related items.
- **Respiratory control:** pr-control-of-respiration (61 items) covers medullary/pontine centres, central/peripheral chemoreceptors, pulmonary reflexes, exercise ventilation, abnormal breathing patterns and clinical respiratory depression. This maps source questions 59–70 and 62–68.
- **Pulmonary function testing:** pr-pulmonary-function-tests (31 items) covers static volumes, measurement methods, spirometry, flow-volume loops, DLCO, obstructive/restrictive patterns and clinical interpretation. This maps source questions 10–14 and 71–87.

These are concept-family routes; diagram-based source questions and exact individual item matches still require a final one-by-one review. No existing verified flags were changed.

### Targeted reinforcement additions

Two independently worded MCQs were added to pr-transport-of-respiratory-gases:

- pr-transport-of-respiratory-gases-031: pulmonary capillary recruitment/distension and increased diffusing capacity during exercise.
- pr-transport-of-respiratory-gases-032: pulmonary artery wedge pressure as an estimate of left atrial pressure.

Both are verified:false and require academic review.

### Source answer-key inconsistencies flagged

1. **Question 7:** the printed key selects the more-compliant liquid-ventilated lung, but the explanation states that compliance is decreased after noting the loss of surface-tension forces. These statements conflict; removal of the air-liquid surface tension component should increase compliance. The keyed option is consistent with the physiology, but the explanation is not.
2. **Question 66:** the options contain a duplicated letter label (two options labelled B), creating a formatting defect even though the explanation identifies low arterial PCO2 as the cause of post-hyperventilation apnoea.

Question 1's diaphragm-only answer is retained as the source's simplified teaching model; external intercostals can also contribute to quiet inspiration, so this should not be treated as an absolute statement in teaching materials. The source answer explanations have not been independently certified. Several diagram-based questions (including compliance curves, spirograms, V/Q diagrams and oxygen dissociation curves) still require visual item-level review.


## Unit VIII item-level reconciliation checkpoint — 2 December 2026

The Unit VIII source section, Aviation, space, and deep-sea diving physiology, was inspected directly (PDF pages 250–253; 8 numbered questions and answer explanations). It tests high-altitude alveolar gas calculations and acclimatisation, acetazolamide before ascent, microgravity, Boyle's law at depth, compressed-gas alveolar oxygen, scuba gas partial pressures and decompression.

The existing pr-hypoxia-and-special-environments bank (50 questions) already covers high-altitude physiology/acclimatisation, inspired and alveolar gas pressures, acetazolamide, spaceflight/microgravity, Boyle's law, compressed-gas diving, nitrogen narcosis, decompression sickness and clinical diving emergencies. The Unit VIII objectives are therefore represented without adding near-duplicate questions. No existing keys or verified flags were changed. The source's worked calculations for questions 1, 5 and 6 were checked and are internally consistent; no definite answer-key contradiction was identified in this short unit.

## Unit IX item-level reconciliation checkpoint — 2 December 2026

The Unit IX source section, The nervous system: general principles and sensory physiology, was inspected directly (PDF pages 254–263 for 60 numbered questions and pages 263–271 for the answer explanations). It covers neuronal membrane potentials and excitability, synaptic transmission, sensory receptor types and transduction, pain/temperature, ascending somatosensory pathways, cortical representation, referred pain, and selected clinical sensory syndromes.

### Existing DxDrill coverage mapped

- **Membrane potentials and neuronal excitability:** pl-excitable-tissues-and-action-potentials (115 items) covers ionic gradients, Nernst/Goldman potentials, resting membrane potential, excitability and action potential principles. This maps source questions 1–2, 7, 26, 36, 44, 54 and related items.
- **Synaptic transmission and integration:** pl-synapses-and-neurotransmitters (40 items) and the synaptic sections of pl-excitable-tissues-and-action-potentials cover presynaptic calcium-dependent release, receptor-mediated excitation/inhibition, second messengers, facilitation, summation, convergence and divergence. This maps source questions 3, 12, 17, 25, 38, 49–50 and 59–60.
- **Sensory receptors, transduction and pain:** pl-receptors-and-reflexes (42 items) covers cutaneous mechanoreceptors, nociceptors, thermoreceptors, receptor potentials, adaptation, referred pain and descending pain modulation. This maps source questions 4–6, 8–11, 16, 23, 30, 32–34, 37, 39–40, 46–48, 51, 55–58.
- **Ascending pathways and neurological localization:** pl-spinal-cord-brain-stem-cerebellum-and-basal-gang (111 items) and pl-cerebrum-eeg-sleep-and-higher-functions (98 items) cover dorsal column–medial lemniscal and anterolateral pathways, thalamic/cortical relays, somatosensory cortex, brainstem pain modulation and clinical tract syndromes. This maps source questions 13–15, 18–22, 24, 27–29, 31, 35, 41–43 and 45.

The source objectives are already strongly represented; no new questions were added to avoid duplication. This is a concept-family crosswalk, not a claim that every source stem has an identical practice equivalent. Existing verified flags were not changed.

### Source answer-key and teaching issues flagged

1. **Question 29:** the stem asks for a pain-suppression pathway neuron group that uses enkephalin, but the printed key selects the nucleus raphe magnus and its explanation says those neurons release serotonin. Enkephalin is associated with inhibitory interneurons in the dorsal horn; the item/options and key need correction before reuse.
2. **Question 53:** the printed explanation attributes migraine prodromal symptoms to vasospasm and cortical ischemia. This is an older explanatory model; contemporary teaching should foreground cortical spreading depolarization for migraine aura and avoid presenting vasospasm as the established general mechanism.

Question 1's wording about the 'greatest EMF' is potentially imprecise because it conflates ionic concentration gradients with electrochemical driving force at a specified membrane potential. The intended answer (sodium, given the stated resting potential) is understandable, but the term should be clarified in any adapted question. The remaining source explanations were reviewed for consistency at a first-pass level; this does not constitute independent academic sign-off.


## Unit X item-level reconciliation checkpoint — 2 December 2026

The Unit X source section, The nervous system: the special senses, was inspected directly (PDF pages 272–285 for 75 numbered questions and pages 285–292 for the printed answer explanations). The questions span visual optics/refraction, retinal anatomy and phototransduction, visual pathways, eye movements and pupillary reflexes, hearing and cochlear mechanics, auditory pathways, vestibular function, taste and olfaction.

### Existing DxDrill coverage mapped

The existing pl-special-senses bank contains 154 questions and already covers the full range of source objectives: ocular optics and refractive errors, lens accommodation and presbyopia, aqueous humour/glaucoma, retinal layers/rods/cones/phototransduction, visual field pathways, LGN and visual cortex, pupillary reflexes and extraocular muscles, middle-ear ossicles and acoustic reflexes, cochlear fluids/hair-cell transduction/tonotopy, central auditory pathways and hearing tests, vestibular receptors/reflexes, gustatory receptors and pathways, and olfactory transduction/pathways. The bank also includes clinical applications such as cataract, glaucoma, retinal vascular disease, optic neuropathy, hearing loss, vestibular disorders and cranial neuropathies.

The source's 75 questions are therefore already strongly represented. No additional question was added because it would mainly duplicate the existing 154-item bank. No existing IDs, answer keys or verification flags were changed. This is a topic-family crosswalk; exact diagram-to-item equivalence still requires visual matching.

### Source answer-key inconsistency flagged

**Question 46:** the stem asks for the cause of hyperopia and option C states that the eyeball is shorter than normal; option D states that it is longer. The printed answer key selects D, but the explanation itself says hyperopia is usually caused by an eyeball that is too short in the anteroposterior direction. The explanation supports C, not the keyed option D. This is a clear source key error and must not be copied into DxDrill.

Other sampled answer explanations were broadly consistent with the intended physiology. A small number of statements (for example, the single-ion description of olfactory receptor depolarisation) are simplified and should be updated when adapting content to contemporary teaching. No academic sign-off is claimed.


## Unit XI item-level reconciliation checkpoint — 2 December 2026

The Unit XI source section, The nervous system: motor and integrative neurophysiology, was inspected directly (PDF pages 297–318 for 122 numbered questions and pages 318–330 for the printed answer explanations). It spans cortical layers and association areas, motor cortex and descending tracts, spinal motor units/reflexes, reticular formation and arousal, cerebellar regions/peduncles/circuitry, basal ganglia, limbic and hypothalamic functions, autonomic physiology, sleep, memory, CSF/brain barriers and vestibular integration.

### Existing DxDrill coverage mapped

- **Motor hierarchy, corticospinal/brainstem pathways and posture:** pl-control-of-posture-and-movement (61 items) covers primary/premotor/supplementary motor cortex, descending motor systems, tone, alpha-gamma coactivation, stretch reflexes, decerebrate rigidity and motor learning. This maps source questions 2–3, 9–16, 19–20, 24, 31, 33, 46–50, 58–60, 63, 70, 75, 83, 85–87 and 93–94.
- **Spinal cord, brainstem and cerebellar circuitry:** pl-spinal-cord-brain-stem-cerebellum-and-basal-gang (111 items) covers reticular formation/ARAS, cerebellar divisions, peduncles, Purkinje/granule/climbing/mossy fibers, spinal pathways and brainstem motor control. This maps source questions 4–8, 17, 23, 34–35, 39–45, 47–48, 53–54, 62, 68, 71–73, 96, 101, 108 and 114.
- **Basal ganglia, limbic system and higher integration:** pl-spinal-cord-brain-stem-cerebellum-and-basal-gang and pl-cerebrum-eeg-sleep-and-higher-functions (98 items) cover basal ganglia loops/disorders, limbic structures, hypothalamus, language, memory, executive function and association cortex. This maps source questions 18, 22, 25–30, 32, 76–77, 79, 89–90, 97–98, 102–105, 109, 111–112, 115–117 and 120–121.
- **Autonomic physiology:** existing autonomic sections in the physiology banks cover sympathetic/parasympathetic outflow, ganglia, neurotransmitters, receptor effects, adrenal medulla and autonomic tone. This maps source questions 6, 12, 36, 44, 57, 66, 74, 81–82, 91, 100 and 107, among related items.
- **Reflexes and vestibular control:** pl-receptors-and-reflexes (42 items), pl-special-senses (154 items) and the motor-control bank cover muscle spindle/Golgi tendon reflexes, withdrawal/crossed-extensor circuits, semicircular canals, otoliths and vestibular hair-cell transduction. This maps source questions 37, 42, 50, 59–60, 73, 80, 85, 87, 92, 101, 110 and 114.
- **Sleep, EEG, CSF and cerebral metabolism:** pl-cerebrum-eeg-sleep-and-higher-functions and the relevant brainstem/CSF sections cover EEG rhythms, REM/NREM, sleep regulation, ventricular CSF pathways, CSF barriers, raised intracranial pressure and cerebral metabolism. This maps source questions 14, 21, 38, 41, 51, 64–65, 69, 78, 88, 95, 106 and 118.

The existing banks are already broad and no new questions were added in this checkpoint, avoiding unnecessary duplication. No existing IDs, keys or verified flags were changed. The crosswalk is by concept family; the source's multi-part and diagram-based items still require final one-by-one matching. The answer explanations sampled across the unit were internally consistent at first pass; this is not independent academic sign-off.

## Unit XII item-level reconciliation checkpoint — 2 December 2026

The Unit XII source section, Gastrointestinal physiology, was inspected directly (PDF pages 331–349 for 67 numbered questions and pages 349–362 for the printed answer explanations). It spans mastication and digestion, intestinal absorption, salivary and gastric secretion, gastrointestinal hormones, esophageal and gastric motility, intestinal slow waves and reflexes, defecation, pancreatic and biliary physiology, mucosal protection, diarrhoeal disease and selected GI pathology.

### Existing DxDrill coverage mapped

- **Digestion and absorption:** pi-digestion-and-absorption (14 items) covers carbohydrate, fat and protein digestion/absorption, lactase-related transport, bile salts, B12, iron, glucose and calcium absorption. pi-accessory-organs (13 items) adds pancreatic enzymes, bile secretion, bile acid synthesis and hepatic nitrogen handling. These cover source questions 1–6, 29, 32, 46, 51 and related items.
- **GI motility, enteric control and hormones:** pi-motor-functions-of-the-gi-tract (24 items) covers myenteric/submucosal plexuses, slow-wave motility, gastric emptying, CCK/GIP/secretin, swallowing, mastication, salivary control, MMCs and defecation. This maps source questions 7–28, 30, 34, 37–39, 42–44 and 63–66.
- **Accessory organ and pancreatic function:** pi-accessory-organs covers secretin/CCK actions, pancreatic bicarbonate and enzyme secretion, zymogen activation, bile salt recycling, gallbladder storage and contraction, and liver metabolism. This maps source questions 3, 11–13, 29, 32, 41, 51 and 64.
- **Gastric mucosal disease and secretion:** the existing gastric secretion/hormone questions cover acid regulation, gastrin, somatostatin, parietal-cell stimulation and ulcer physiology, but source items identify a need for more clinical application of achlorhydria, NSAID mucosal injury, gastrinoma testing and H. pylori-related injury.

### Targeted reinforcement additions

Eight independently worded, unverified MCQs were added to address gaps in applied practice:

- pi-digestion-and-absorption-015: lactose malabsorption and breath hydrogen.
- pi-digestion-and-absorption-016: achlorhydria and pepsin-dependent protein digestion.
- pi-motor-functions-of-the-gi-tract-025: direct parietal-cell secretagogues and synergistic acid secretion.
- pi-motor-functions-of-the-gi-tract-026: Hirschsprung disease and distal enteric aganglionosis.
- pi-motor-functions-of-the-gi-tract-027: secretin stimulation test in gastrinoma.
- pi-motor-functions-of-the-gi-tract-028: NSAID-related weakening of the gastric mucosal barrier.
- pi-accessory-organs-014 and -015: cholera toxin-mediated CFTR secretion and conjugated hyperbilirubinaemia from biliary obstruction.

All additions are verified:false and require academic review. Existing IDs and verified flags were preserved.

### Source explanation issue flagged

**Question 40:** the source explanation correctly identifies cholera toxin-mediated persistent Gs/adenylate cyclase activation and increased cAMP, but describes the chloride channels as being irreversibly opened. The channel itself is not irreversibly opened; the toxin causes persistent signalling that increases CFTR activity. DxDrill's new item uses the more accurate signalling mechanism.

The source crosswalk is by concept family and not a claim of exact one-to-one question equivalence. Diagram-based hormone/pressure traces and the remaining individual answer explanations still require final visual and academic review.

## Unit XIII item-level reconciliation checkpoint — 2 December 2026

The Unit XIII source section, Metabolism and temperature regulation, was inspected directly (PDF pages 363–372 for 41 numbered questions and pages 372–378 for the printed answer explanations). It covers lipid oxidation and triglyceride mobilisation, glycolytic regulation and energy production, glucose transport, amino-acid catabolism and urea formation, nitrogen balance/protein turnover, bilirubin and gallstones, hepatic circulation/portal hypertension/ascites, appetite and obesity signals, respiratory quotient, basal metabolic rate, thermoregulation, fever, heat loss and heatstroke.

### Existing DxDrill coverage mapped

- **Carbohydrate, lipid and amino-acid metabolism:** bc-metabolism-of-biomolecules (168 items) and bc-enzymes-and-bioenergetics (50 items) cover beta-oxidation, glycolysis/PFK regulation, oxidative phosphorylation, transamination, amino-acid catabolism, urea cycle and metabolic fuel selection. This maps source questions 1, 5, 10–12, 17–19, 24, 27–30 and related items.
- **Nutrition, vitamins, appetite and obesity:** ba-nutrition-vitamin-and-mineral-metabolism (68 items), ba-hormones-special-organs-and-neurochemistry (90 items) and pi-diets-bmr-and-malnutrition (7 items) cover micronutrients, leptin/ghrelin and appetite signalling, energy balance, RQ, BMR, starvation and nitrogen balance. This maps source questions 22–23, 26, 33–41.
- **Temperature regulation:** phys-temperature (27 items) covers hypothalamic set-point, pyrogens, antipyretics, heat gain/loss, sweating, heatstroke, acclimatisation and non-shivering thermogenesis. This maps source questions 2, 6, 13, 15, 21–23 and 25.
- **Hepatic, bilirubin and fluid consequences:** ba-haemoproteins-and-haemoglobin-metabolism (45 items), ba-hormones-special-organs-and-neurochemistry and existing fluid/vascular banks cover heme breakdown, bilirubin conjugation, gallstones, albumin, portal hypertension, ascites and edema. This maps source questions 3–9, 14, 16, 20, 28–29 and 31–32.

### Targeted reinforcement additions

Two independently worded calculation/application MCQs were added to pi-diets-bmr-and-malnutrition:

- pi-diets-bmr-and-malnutrition-008: estimate protein catabolism from 24-hour urinary nitrogen, accounting for non-urinary nitrogen loss.
- pi-diets-bmr-and-malnutrition-009: interpret a low respiratory quotient in untreated type 1 diabetes with predominant fat oxidation.

Both are verified:false and require academic review. Existing topic IDs and verified flags were preserved.

### Source answer-key/wording issues flagged

1. **Question 40:** the answer explanation identifies niacin, but the printed option list labels niacin as E while the answer key says F. The keyed letter is invalid for the displayed options; the intended content answer is niacin (option E).
2. **Question 19:** the exception is correctly identified as the statement that pyruvate combines with NAD+ to form lactate and NADH. The accompanying explanation describes the redox direction imprecisely. The physiologically correct reaction is pyruvate reduction by NADH to lactate, regenerating NAD+ so glycolysis can continue.

The source crosswalk is by concept family; diagram-based items and all individual source-to-bank matches still require final review. No claim of independent academic sign-off is made.

## Unit XIV item-level reconciliation checkpoint — 2 December 2026

The Unit XIV source section, Endocrinology and reproduction, was inspected directly (PDF pages 379–411 for 149 numbered questions and pages 411–429 for the printed answer explanations). It covers pituitary and hypothalamic regulation, thyroid and adrenal disease, insulin/glucose regulation, calcium and bone, ovarian and testicular function, pregnancy/placenta/parturition/lactation, fetal circulation, puberty, reproductive endocrinology and hormone signalling.

### Existing DxDrill coverage mapped

- **Pituitary, hypothalamus, thyroid and adrenal physiology:** pe-hypothalamus-and-pituitary, pe-other-hormones and pe-adrenal-glands cover the principal axes, feedback, thyroid hormone, ADH, GH, ACTH/cortisol, aldosterone and calcium regulation. ba-hormones-special-organs-and-neurochemistry adds broad hormone synthesis, transport and receptor coverage. These map source questions 2–4, 13, 15, 24–29, 32–33, 35, 38, 40–44, 46, 52, 56, 61, 68, 74, 82, 84, 86–88, 90–91, 93, 98–103, 107, 111, 114–115, 120, 124, 127–128, 130–133, 139, 141–145, 147–149.
- **Pancreatic/endocrine metabolic regulation:** pe-pancreas and the biochemical hormone/metabolism banks cover insulin and glucagon, beta-cell secretion, diabetes, growth hormone and cortisol effects, and metabolic responses. This maps source questions 6–8, 30, 42, 49–50, 79–80, 85, 95, 97, 100–101, 106, 109 and 113.
- **Female and male reproductive physiology:** pp-female-reproductive-system-and-ovarian-cycle, pp-male-reproductive-system and pe-gonadal-hormones cover follicular development, LH surge, luteal hormones, menstrual feedback, spermatogenesis, Sertoli/Leydig cells, inhibin, erection and ejaculation. This maps source questions 1, 9–12, 16–18, 21–22, 34, 37, 39, 45, 48, 77–78, 94, 96, 104, 108, 116, 119 and 121.
- **Pregnancy, placenta, fetal transition and lactation:** pp-pregnancy-and-parturition covers placental hormones, early pregnancy, fetal circulation, labour and lactation. This maps source questions 5, 14, 23, 31, 47, 51, 83, 89, 92, 110, 112, 122–123, 125–126, 129, 134–137, 140, 142–143 and 146.
- **Calcium/bone and renal-endocrine integration:** pe-other-hormones, phys-renal-endocrine and ba-nutrition-vitamin-and-mineral-metabolism cover PTH, vitamin D activation, bone turnover and calcium/phosphate balance. This maps source questions 4, 13, 29, 33, 41, 86, 91, 98, 105, 117, 126, 132 and 141.

### Targeted reinforcement additions

Seven independently worded, unverified MCQs were added to reinforce areas where the small dedicated physiology banks were thin:

- pe-adrenal-glands-007: 11β-HSD2 deficiency and apparent mineralocorticoid excess.
- pe-hypothalamus-and-pituitary-007: pituitary stalk interruption and loss of dopamine inhibition of prolactin.
- pe-other-hormones-006: PTH stimulation of renal 1α-hydroxylase and active vitamin D formation.
- pe-gonadal-hormones-006: mid-luteal progesterone production by the corpus luteum.
- pp-female-reproductive-system-and-ovarian-cycle-006: sustained estradiol positive feedback and the preovulatory LH surge.
- pp-pregnancy-and-parturition-008: oxytocin-mediated milk ejection.
- pe-pancreas-009: combined glucose and amino-acid stimulation of insulin secretion.

All additions are verified:false and require academic review. Existing topic IDs and verified flags were preserved.

### Source teaching/key issues flagged

1. **Question 13:** the source describes UV light as directly converting cholesterol to 25-hydroxycholecalciferol. The correct cutaneous step is UVB conversion of 7-dehydrocholesterol to previtamin D3, which isomerises to cholecalciferol; 25-hydroxylation occurs later in the liver. The source wording is inaccurate.
2. **Question 126:** the explanation says estrogen production in women falls to zero after menopause. Ovarian estrogen production falls sharply, but peripheral aromatisation and adrenal-derived precursors continue to contribute circulating estrogens; this should be presented as a marked decline rather than literal zero.

Question 10 uses the outdated term 'hermaphroditism'; adapted clinical content should use a specific 46,XX testicular/ovotesticular difference of sex development diagnosis where appropriate. The source-to-bank mapping remains a concept-family crosswalk, not academic sign-off or proof of exact item equivalence.

## Unit XV item-level reconciliation checkpoint — 2 December 2026

The Unit XV source section, Sports physiology, was inspected directly (PDF pages 430–433; 10 numbered questions and answer explanations). It covers immediate and sustained energy systems, sex-related muscle mass, muscle strength versus power, slow- and fast-twitch fibre properties, endurance-athlete cardiac output and oxygen uptake, nutritional glycogen loading, resistance-training adaptation, smoking effects on pulmonary function and anabolic-steroid risks.

### Existing DxDrill coverage mapped

- **Skeletal muscle fibres, strength, power and training adaptation:** phys-muscle (94 items) already covers fibre types, contractile mechanics, energy systems, hypertrophy and exercise physiology. This maps source questions 1–4 and 8.
- **Cardiovascular adaptation to endurance exercise:** pc-cardiac-output covers stroke volume, cardiac output, heart-rate responses and exercise physiology. This maps source question 5.
- **Respiratory adaptation and oxygen transport:** pr-transport-of-respiratory-gases and pr-mechanics-of-breathing cover exercise oxygen consumption/diffusing capacity, ventilation and the pulmonary effects of smoking. This maps source questions 6 and 9.
- **Nutrition and fuel availability:** pi-diets-bmr-and-malnutrition and bc-metabolism-of-biomolecules cover carbohydrate loading, glycogen storage, substrate oxidation and energy balance. This maps source question 7.
- **Androgen and anabolic-steroid effects:** pe-gonadal-hormones and ba-hormones-special-organs-and-neurochemistry cover testosterone actions, feedback and reproductive suppression. This maps source questions 2 and 10.

The existing question banks already cover the main learning objectives; no new questions were added to avoid duplication. No existing IDs, answer keys or verified flags were changed.

### Source wording and answer-quality issues flagged

1. **Question 1:** options B (phosphagen system) and D (phosphocreatine system) substantially overlap; the phosphagen system includes stored ATP and phosphocreatine. The item does not provide a clean single-best distinction.
2. **Question 4:** the explanation contains an obvious wording error, stating that fast-twitch fibres depend more on anaerobic systems than fast-twitch fibres. The intended comparison is fast-twitch versus slow-twitch fibres.
3. **Question 6:** the explanation's claim that training increases maximal oxygen consumption by only about 10% is too categorical. Training response varies with baseline fitness, programme, duration and individual biology; it should not be presented as a universal ceiling.

The unit is small and well represented in existing banks. This checkpoint completes the source-unit inventory but does not constitute independent academic sign-off for every item in the 433-page source.
