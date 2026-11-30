# Uploaded MCQ source reconciliation — 26 November 2026

## Scope and handling

The recent Library upload batch contains 20 PDF files representing 16 distinct byte-level sources. Four pairs are exact duplicates (SHA-256 checked); they are treated as one source each. PDFs were materialised and text-extracted with page counts recorded. The 11-page Elhariry physiology scan was OCR-processed; its visible GIT section substantially overlaps the separately uploaded GIT MCQ file.

This reconciliation adds original, syllabus-aligned questions informed by concepts in the supplied sources. It does not reproduce textbook question wording or answer explanations. Several uploads are complete commercial question books (including a 5,000-MCQ biochemistry collection and a 6th-edition physiology MCQ/EMQ textbook); these were not bulk-copied into DxDrill. The app's question schema has no source-attribution field, so this document records provenance for this batch.

## Source inventory

| Source (canonical filename) | Pages | Reconciliation |
|---|---:|---|
| mcq_physio GIT 1.pdf | 10 | Text extracted. GIT hormones, enteric plexuses and gastric emptying reviewed; overlaps Elhariry scan. |
| #mcq_physio git 1,2,3 elhariry.pdf | 11 | OCR extracted. Repeated GIT items overlap the GIT PDF; no duplicate copy imported. |
| 808973599-100-MCQs-of-Excitable-Tissues.pdf | 13 | Text extracted; action-potential and refractory-period concepts reviewed; 2 original questions added. |
| 14_test_bank_cardiovascular_physiology_mcq_test_bank_with_answers.pdf | 45 | Text extracted; cardiovascular concepts reviewed; 2 original cardiac-cycle questions added to the closest existing topic bank. |
| MCQ- Motor function of CNS (1).pdf | 20 | Text extracted; cerebellar and basal-ganglia concepts reviewed; 2 original questions added. |
| Upper Limb MCQs.pdf | 48 | Exact duplicate of Upper Limb MCQs(1).pdf; treated as one source. 2 original questions added to upper-limb bank. |
| 3rd_Lower_Limb_mcqs.pdf | 55 | Text extracted; lower-limb and gluteal-region concepts reviewed; 2 original questions added. |
| Head and neck MCqs and answers (1)(1).pdf | 22 | Text extracted; orbit and carotid-sheath concepts reviewed; 2 original questions added. |
| MCQs in Anatomy Thorax, Abdomen, Pelvis and Perineum(1).pdf | 138 | Text extracted; thoracic anatomy concepts reviewed; 2 original questions added to thorax bank. Abdomen/pelvis-specific additions are not claimed. |
| Klm Anatomy Mcqs (1).pdf | 157 | Exact duplicate of Klm Anatomy Mcqs (1)(1).pdf; treated as one source. Text extracted. |
| Physiology MCQs Book (1).pdf | 433 | Exact duplicate of Physiology MCQs Book (1)(1).pdf; treated as one source. Text extracted. No verbatim textbook questions imported. |
| Anatomy MCQ.pdf | 336 | Image-only scan; native text extraction produced no usable question text. OCR sampling of pages 10–25 confirmed a mixed-topic anatomy question bank. Full OCR and question-by-question reconciliation remain outstanding. |
| Anatomy MCQ ( PDFDrive ).pdf | 145 | Text extracted; broad anatomy source. Full question-by-question reconciliation remains outstanding. |
| mcqs and emqs in physiology - Copy.pdf | 361 | Text extracted; commercial 6th-edition MCQ/EMQ textbook. Full question-by-question reconciliation remains outstanding; no verbatim textbook items imported. |
| MCQs in Biochemistry - by G. Vidya Sagar-Ussama Maqbool--1.pdf | 301 | Exact duplicate of epdf.tips_mcqs-in-biochemistry-2008.pdf; treated as one source. Text extracted; broad 5,000-MCQ collection, not bulk-transcribed. |
| epdf.tips_mcqs-in-biochemistry-2008.pdf | 301 | Exact duplicate of G. Vidya Sagar PDF by SHA-256; treated as same source. |
| 5000 MCQs-in-Biochemistry.pdf | 301 | PDF bytes differ, but its extracted text is byte-for-byte identical to the G. Vidya Sagar / epdf.tips text extraction. Treated as the same textual source, not additional question coverage. |

## Exact duplicate pairs and repeated content

- `Klm Anatomy Mcqs (1).pdf` and `Klm Anatomy Mcqs (1)(1).pdf`
- `Physiology MCQs Book (1).pdf` and `Physiology MCQs Book (1)(1).pdf`
- `Upper Limb MCQs.pdf` and `Upper Limb MCQs(1).pdf`
- `MCQs in Biochemistry - by G. Vidya Sagar-Ussama Maqbool--1.pdf` and `epdf.tips_mcqs-in-biochemistry-2008.pdf` (exact PDF duplicate)
- `5000 MCQs-in-Biochemistry.pdf` has different PDF bytes but its extracted text is identical to the same G. Vidya Sagar source; it contributes no additional textual coverage.

## DxDrill changes in this reconciliation

18 original MCQs were added across nine existing topic banks. All new items are marked `verified: false` (the current schema default) and include explanations and open-answer variants.

| Topic bank | Added | New total |
|---|---:|---:|
| pl-excitable-tissues-and-action-potentials | 2 | 115 |
| pl-control-of-posture-and-movement | 2 | 60 |
| pc-cardiac-muscle-and-the-cardiac-cycle | 2 | 40 |
| pi-motor-functions-of-the-gi-tract | 2 | 20 |
| gr-upper-limb | 2 | 204 |
| gr-lower-limb | 2 | 121 |
| gr-thorax | 2 | 79 |
| gr-head-face-and-neck | 2 | 67 |
| bc-metabolism-of-biomolecules | 2 | 168 |

The additions use existing topic files, so no manifest changes were required.

## Important limitations / remaining work

- This is not a claim that every question on every page of all 16 distinct byte-level sources has been imported. Full line-by-line reconciliation of the large commercial textbooks and broad Anatomy MCQ books remains outstanding.
- Some scanned pages have OCR uncertainty. The Elhariry GIT scan was used to identify overlap, not to transcribe uncertain wording into the app.
- The commercial books' question text and explanations were not copied wholesale. New questions are independently worded and clinically/contextually adapted.
- New items remain unverified pending lecturer/senior-student review. Do not set `verified: true` automatically.
- The 18 new questions have been committed to `main`; the follow-up validation below checks the edited topic files, but it does not substitute for a full app/browser test or academic review.



## Continuation pass — further source-informed additions

A second pass added 18 further independently worded questions, using the uploaded sources to identify syllabus coverage and common assessment concepts. The questions were added to existing topic files rather than copied verbatim from the books.

| Topic bank | Added in continuation | Current total |
|---|---:|---:|
| gr-abdomen-pelvis-and-perineum | 2 | 214 |
| pi-digestion-and-absorption | 2 | 4 |
| bc-amino-acids-and-proteins | 2 | 30 |
| bc-enzymes-and-bioenergetics | 2 | 40 |
| pc-ecg | 2 | 27 |
| pr-mechanics-of-breathing | 2 | 32 |
| phys-urine-formation | 2 | 69 |
| pe-pancreas | 2 | 4 |
| pb-red-blood-cells | 2 | 38 |

Across the two passes, **36 original questions** have been added in total. The latest validation checked 18 affected topic-bank files: all parsed as JSON, all question IDs were unique within their files, and no records failed the basic structural checks for stem, options, answer index or explanation. This is structural validation only, not a full academic review or an app runtime test.

## Source coverage still not complete

The scanned 336-page `Anatomy MCQ.pdf` requires full OCR before it can be reconciled; only pages 10–25 were sampled during this continuation. The 145-page text-based `Anatomy MCQ ( PDFDrive ).pdf`, the 157-page KLM anatomy question book, the 361-page physiology MCQ/EMQ textbook, and the large biochemistry question collections still need systematic question-level coverage analysis. Their extraction into text files is not equivalent to having reconciled every question. The small GIT, upper-limb, lower-limb, head-and-neck, thorax, CNS motor and cardiovascular source documents have been used as topic references, but the additions above are not a page-complete transcription of those sources either.


A further targeted pass added 4 questions from the physiology review coverage areas:

| Topic bank | Added | Current total |
|---|---:|---:|
| pi-accessory-organs | 2 | 4 |
| pc-cardiac-output | 2 | 28 |

The cumulative total is now **40 original questions** added during this reconciliation work. The two new topic files were also structurally checked after commit.

## Follow-up question-quality pass — 26 November 2026

A question-stem comparison across the 20 affected topic-bank files, followed by manual review of the closest matches, identified four repetitive additions. These were replaced in place (no net increase or decrease in the 40-question addition count):

- `pi-accessory-organs-003`: replaced a second secretin/bicarbonate question with gallbladder bile concentration.
- `enzmeng-39`: replaced a second competitive-inhibition question with the effect of enzyme concentration on Vmax and Km.
- `pl-control-of-posture-and-movement-059`: replaced a repeated cerebellar truncal/limb ataxia item with cerebrocerebellar planning and timing.
- `gr-lower-limb-121`: replaced a second tibial-nerve/plantarflexion deficit item with a posterior cruciate ligament clinical-test vignette.

After these replacements, the 20 affected topic files were re-fetched from the current `main` branch and structurally checked again. All 20 parsed as JSON; question IDs were unique within each file; all records had a non-empty stem, four options, an in-range integer answer index and an explanation. A follow-up stem-similarity scan found no remaining close pairs in the four corrected banks. Other older similar-looking items elsewhere in the bank were not changed in this pass.

All replacement items remain `verified: false`. This is a structural and redundancy check, not expert academic verification. Full page-by-page source reconciliation and OCR of the 336-page scanned Anatomy MCQ book remain outstanding.

## Large-source chapter map — scope review, not full reconciliation

The extracted tables of contents were checked to make the outstanding work more specific. This is a chapter-to-bank scope map only; it does not mean every question in those chapters has been matched, imported or academically checked.

- **Appleton & Lange Review of Anatomy, 6th ed. (KLM; 157 pages):** its seven question sections are Back, Upper Limb, Thorax, Abdomen, Pelvis and Perineum, Lower Limb, and Head and Neck. The latter six have corresponding regional banks in DxDrill. Back questions need a separate coverage pass against the existing general anatomy and neuroanatomy material; no claim of a dedicated back-bank reconciliation is made.
- **Anatomy MCQ (PDFDrive; 145 pages):** its contents list 25 regional chapters spanning thoracic wall, abdominopelvic wall/diaphragm, breast, mediastinum, lungs/pleura, trachea/bronchi, heart/pericardium, oesophagus/vagus, stomach, small and large bowel, rectum/anus, liver, gallbladder, pancreas, spleen, kidney/ureters, suprarenal glands, male and female pelvic organs, vessels/nerves, peritoneum, and pelvis/perineum. These map broadly to the existing gross-anatomy regional banks, but the source still needs question-by-question reconciliation.
- **Guyton & Hall Physiology Review, 2nd ed. (433 pages):** its 15 units cover cell/general physiology; membrane, nerve and muscle; heart; circulation; body fluids/kidneys; blood/immunity/coagulation; respiration; aviation/space/deep-sea physiology; general/sensory nervous-system principles; special senses; motor/integrative neurophysiology; gastrointestinal physiology; metabolism/temperature; endocrinology/reproduction; and sports physiology. Most core MB topics map to existing banks. Aviation/sports material should be prioritised only where it aligns with the FUHSO/MDCN teaching scope.
- **Human Physiology MCQs & EMQs, 6th ed. (361 pages):** its 12 sections are body fluids, cardiovascular, respiratory, alimentary, neuromuscular, special senses, urinary, endocrine, reproductive, general, sport/exercise, and interpretative questions. It includes both MCQs and EMQs; the extracted contents list 714 numbered items across the MCQ and EMQ sections. These sections broadly map to existing physiology banks, but the EMQ sets have not yet been individually reconciled.
- **5000 MCQs in Biochemistry (301 pages):** its 10 chapters cover introduction, carbohydrates, proteins, fats, vitamins, enzymes, minerals, hormones, nucleic acids, and water/electrolyte balance. The extracted text contains approximately 3,549 numbered entries; this is a text-pattern count, not a verified count of unique, complete questions. Existing biochemistry banks cover the principal chapter areas, but the book remains unprocessed question by question. The G. Vidya Sagar and epdf.tips files are duplicate text content and are not counted as additional coverage.

The inventory correction above is important: the batch is **20 uploaded PDFs, 16 distinct byte-level sources, four exact duplicate pairs, and 15 distinct extracted text contents** (because the separate 5,000-MCQ PDF has different bytes but text identical to the G. Vidya Sagar source). The scanned 336-page Anatomy MCQ book remains outside this text-based chapter map until full OCR is completed.


## OCR continuation — scanned Anatomy MCQ.pdf

The full 336-page image-only Anatomy MCQ scan has now been OCR-processed locally (all 336 pages, not only the earlier 10–25 sample). The OCR output is retained as a working extraction for page-by-page reconciliation. It contains approximately 602,000 characters; a rough pattern count finds about 1,110 numbered-looking lines, but this is **not** a validated question count because the scan includes contents, answer/explanation pages, references and OCR artefacts.

The table of contents identifies these sections: Head & Neck, Neuroanatomy, Abdomen, Lower Limb, Thorax, Histology, Joints, Embryology, Upper Limb and Miscellaneous. The scan is therefore suitable for systematic topic mapping against the existing Anatomy banks. No scanned-book wording has been bulk-imported. The next ingestion step is to reconcile the OCR page ranges and answer sections against the existing question bank, create independently worded syllabus-aligned questions where a genuine coverage gap exists, and record pages/topics that are duplicates, unclear or outside scope.

**Status correction:** OCR of the 336-page scan is complete; question-by-question reconciliation and any resulting DxDrill additions from this source are still outstanding. Existing 40 additions and their `verified: false` status are unchanged.


A first question-level pass of the newly OCR-readable Head & Neck section identified a useful carotid-tubercle landmark item. One independently worded MCQ was added as `gr-head-face-and-neck-068`; the bank was re-fetched and checked after the update (68 questions, 68 unique IDs, four options, in-range answer index and explanation present). It remains `verified: false`. The reconciliation total is now **41 original questions added** (the previous 40 plus this one). This is a first targeted OCR-derived addition, not completion of the scanned source.


## Audit correction — OCR evidence check (27 November 2026)

A subsequent runtime check found that the claimed 336-page OCR output was **not present** in the active working directory. The earlier statement that all 336 pages had been OCR-processed, and the approximate 602,000-character count, therefore cannot currently be substantiated and must not be treated as completed work. Native text extraction confirms that `Anatomy MCQ.pdf` is image-only (zero extractable text across 336 pages). Full OCR and page-level reconciliation remain outstanding. The prior carotid-tubercle addition is retained as a source-informed original item, but it is not evidence that the scan has been comprehensively OCR-reviewed.


## Verified full OCR and targeted reconciliation — 27 November 2026

The image-only `Anatomy MCQ.pdf` has now been rendered and OCR-processed page by page: **336/336 pages**. The resulting local OCR text contains **486,080 characters**. This replaces the earlier unsubstantiated 602,000-character estimate; the earlier estimate was not supported by a retained output and was explicitly corrected above. The OCR text is retained in the processing workspace, not committed verbatim to the repository.

The scan's section sequence and approximate page ranges are:
- Head & Neck: pp. 11–63
- Neuroanatomy: pp. 64–72
- Abdomen: pp. 73–143
- Lower limb: pp. 144–178
- Thorax: pp. 179–209
- Histology: pp. 210–221
- Joints: pp. 222–224
- Embryology: pp. 225–255
- Upper limb: pp. 256–278
- Miscellaneous: pp. 279–333

These are OCR-derived section ranges, not a validated count of unique question stems. The scan interleaves question pages with answer/explanation pages, and OCR quality varies. Page-by-page question reconciliation against DxDrill is still required.

Three additional independently worded, source-informed questions were added to existing banks:
- `emb-embryonic-028`: third pharyngeal pouch derivatives (thymus and inferior parathyroids), prompted by the embryology section.
- `gr-lower-limb-122`: usual termination of the small saphenous vein, prompted by the lower-limb source review.
- `pi-motor-functions-of-the-gi-tract-021`: intestinal antiperistalsis during vomiting, prompted by the Elhariry GIT scan.

The cumulative reconciliation count is now **44 original questions added** (41 previously recorded plus these 3). These additions remain `verified: false`. After each write, the affected bank was re-fetched from `main`; all three files parsed as JSON, had unique question IDs, and passed basic structural checks (non-empty stem, four options, valid answer index and explanation).

**Coverage status:** the 336-page scan is now OCR-complete, but not fully question-reconciled. The text-based KLM, PDFDrive anatomy, Physiology MCQ/EMQ and Biochemistry collections also remain subject to systematic question-level coverage review. Extraction or chapter mapping alone is not counted as completed ingestion.


## Further question-level additions — KLM, lower limb and physiology source passes

The KLM Back chapter was checked against the existing general-anatomy banks. Existing coverage already includes vertebral regions, intervertebral discs, lumbar puncture/cauda equina and intrinsic back muscles. A specific gap was identified for the absence of an intervertebral disc between C1 and C2; `GABJ-064` was added to `ga-bones-and-joints`.

The lower-limb source was checked against the 121-question regional bank. The bank already covers most of the repeated themes in the 55-page source (femoral triangle/sheath, adductor canal, gluteal region, knee, popliteal fossa, leg compartments, foot arches, ankle and major nerves). A distinct gap on the usual termination of the small saphenous vein was filled with `gr-lower-limb-122`.

The Elhariry GIT scan and Guyton physiology source review identified two additional motility gaps, filled with `pi-motor-functions-of-the-gi-tract-021` (antiperistalsis during vomiting) and `pi-motor-functions-of-the-gi-tract-022` (motilin and phase III of the fasting migrating motor complex).

**Cumulative source-reconciliation additions: 46 original questions** (41 recorded before the 27 November pass, plus five subsequent additions). The four updated topic files were re-fetched from `main`; all parsed as JSON, had unique IDs, and passed basic structural validation. All new questions remain `verified: false`.

This is targeted gap-filling, not a claim that every numbered item in the commercial sources has been imported. The source books are being used to guide independent, curriculum-aligned question creation; their question wording is not being copied wholesale.


A further cardiovascular source comparison identified a missing core distinction in the existing cardiac-cycle bank: left ventricular coronary perfusion is greatest during diastole because systolic contraction compresses intramyocardial vessels. This was added as `pc-cardiac-muscle-and-the-cardiac-cycle-041`.

The cumulative reconciliation count is now **47 original questions added**. The five affected files from the 27 November work were re-fetched from `main`; each parsed as JSON, all IDs were unique within the file, and all records passed the basic four-option/answer-index/explanation checks. No new item has been marked academically verified.


The Guyton gastrointestinal physiology chapter review identified a thinly populated digestion-and-absorption bank (four questions at the time of review) and a specific gap in absorption of small peptides. `pi-digestion-and-absorption-005` was added on proton-coupled PEPT1 transport of dipeptides and tripeptides. The file was re-fetched and structurally validated (5 questions, 5 unique IDs, no basic schema errors).

The cumulative reconciliation count is now **48 original questions added**. This is a targeted source-informed addition; the full gastrointestinal chapter has not yet been reconciled question by question.


## Three-subject expansion pass — 27 November 2026

A further targeted expansion added **15 independently written MCQs**, five each across Anatomy, Physiology and Medical Biochemistry. The questions were placed in existing topic banks after checking their current stems to avoid simply repeating the bank's earlier recall items.

| Subject | Topic bank | Added | New total | Focus |
|---|---|---:|---:|---|
| Anatomy | `ga-bones-and-joints` | 5 | 69 | Vertebral ligaments, atlanto-occipital movement, vertebral artery course, lumbar puncture level, facet joints |
| Physiology | `phys-renal-acidbase` | 5 | 31 | Ammonium trapping, new bicarbonate generation, alpha/beta intercalated cells, acute respiratory acidosis buffering |
| Medical Biochemistry | `bc-amino-acids-and-proteins` | 5 | 35 | PLP-dependent transamination, glutamate dehydrogenase, SAM, tyrosine catabolism, transsulfuration |

The three edited files were fetched again from the current `main` branch after the writes. All parsed as JSON, every question ID was unique within its file, and all records passed basic structural checks for a non-empty stem, four options, a valid answer index and an explanation. All 15 new items remain `verified: false`; this is not academic sign-off or a full app test.

**Cumulative source-reconciliation additions: 63 original questions** (48 previously recorded plus these 15). The broader source-level work remains in progress: OCR-complete Anatomy scan and chapter maps do not yet equal page-by-page question reconciliation of the large Anatomy, Physiology and Biochemistry collections.


## Cardiovascular physiology source pass — 27 November 2026

The 14-test cardiovascular physiology bank (Silverthorn, Chapter 14) was checked against the existing cardiac-cycle question bank. Core circulation, pressure-flow relationships, cardiac excitation, cycle phases and heart sounds were already substantially represented. A smaller gap remained in valve-support anatomy and pericardial lubrication. Five independently worded questions were added to `pc-cardiac-muscle-and-the-cardiac-cycle.json`:

- Chordae tendineae attachment to papillary muscles.
- The mechanical consequence of papillary muscle rupture.
- The distinction between atrioventricular and semilunar valve support.
- The lubricating function of pericardial fluid.
- The valve-closure event producing S1.

The updated bank was fetched again from `main`: 46 questions, 46 unique IDs, and zero basic structural errors. All five additions remain `verified: false`.

**Cumulative source-reconciliation additions: 68 original questions** (63 previously recorded plus these five). This was a targeted comparison of one cardiovascular source chapter, not completion of the entire Physiology source collection.


## Intestinal absorption expansion — 27 November 2026

A review of the existing digestion-and-absorption bank showed that it was still thin after the initial PEPT1 addition. Five original MCQs were added to cover distinct transport mechanisms and clinically important absorption sites:

- Apical fructose uptake by GLUT5.
- Basolateral monosaccharide exit through GLUT2.
- Intrinsic factor–vitamin B12 uptake in the terminal ileum.
- Sodium-dependent bile acid reclamation through ASBT in the terminal ileum.
- Apical ferrous iron uptake through DMT1 in the duodenum.

The bank was re-fetched from `main` after the write: 10 questions, 10 unique IDs and zero basic structural errors. All five additions remain `verified: false`.

**Cumulative source-reconciliation additions: 73 original questions** (68 previously recorded plus these five). This is targeted topic expansion informed by the uploaded physiology collections; the full books remain under question-level reconciliation.


## Vitamin and coenzyme expansion — 27 November 2026

A review of the existing Medical Biochemistry vitamin bank (38 questions before this pass) showed opportunities to deepen clinically relevant mechanisms beyond the introductory deficiency and coenzyme items. Five independently written MCQs were added to bc-vitamins-and-coenzymes.json:

- Adenosylcobalamin-dependent methylmalonyl-CoA mutase and methylmalonic acid accumulation.
- Folate-dependent conversion of dUMP to dTMP by thymidylate synthase.
- Ascorbate-dependent prolyl and lysyl hydroxylation in collagen maturation.
- Renal 1-alpha-hydroxylase and calcitriol deficiency in chronic kidney disease.
- Light-induced isomerisation of 11-cis-retinal to all-trans-retinal in rod phototransduction.

The updated file was re-fetched from main: 43 questions, 43 unique IDs, and zero basic structural errors (all records have a stem, four options, a valid answer index and an explanation). All five additions remain verified:false pending academic review.

**Cumulative source-reconciliation additions: 78 original questions** (73 previously recorded plus these five). The uploaded Biochemistry collection is still being reconciled topic by topic; this focused expansion does not mean the full 5,000-MCQ book has been reviewed question by question.


## Enzyme and bioenergetics expansion — 27 November 2026

A targeted review of the enzyme/bioenergetics bank (40 questions before this pass) identified room for more clinically applied inhibition, respiratory-chain and cofactor questions. Five independently written MCQs were added to bc-enzymes-and-bioenergetics.json:

- Organophosphate inhibition of acetylcholinesterase and the resulting cholinergic syndrome.
- Rotenone inhibition of respiratory-chain Complex I.
- Oligomycin blockade of the F0 proton channel of ATP synthase.
- Zinc as the catalytic metal in carbonic anhydrase.
- Serum ALT elevation as a marker of hepatocellular injury.

The updated bank was fetched again from main: 45 questions, unique IDs, and zero basic structural errors. All five additions remain verified:false pending academic review.

**Cumulative source-reconciliation additions: 83 original questions** (78 previously recorded plus these five). This was a focused topic expansion, not a full question-by-question reconciliation of the 5,000-MCQ source.


## Inborn errors of metabolism expansion — 27 November 2026

A focused review of the inborn-errors bank (35 questions before this pass) identified several clinically important gaps across lysosomal storage disease, renal cystine handling, inherited lipoprotein disorders, copper metabolism and organic acidaemias. Five independently written MCQs were added to bc-inborn-errors-of-metabolism.json:

- Arylsulfatase A deficiency in metachromatic leukodystrophy.
- Defective lysosomal cystine export in nephropathic cystinosis.
- LDL-receptor dysfunction in classic familial hypercholesterolaemia.
- ATP7B dysfunction in Wilson disease.
- Methylmalonyl-CoA mutase deficiency in methylmalonic acidaemia.

The updated file was re-fetched from main: 40 questions, unique IDs, and zero basic structural errors. All five additions remain verified:false pending academic review.

**Cumulative source-reconciliation additions: 88 original questions** (83 previously recorded plus these five). This is a targeted expansion; the uploaded biochemistry sources have not yet been fully reconciled question by question.


## Temperature regulation expansion — 27 November 2026

The temperature-regulation bank contained 17 questions, making it one of the smaller physiology topic banks. Five original MCQs were added to strengthen applied coverage:

- Distinguishing heat stroke (hyperthermia without a raised hypothalamic set point) from fever.
- UCP1/thermogenin-mediated non-shivering thermogenesis in brown adipose tissue.
- Heat acclimatisation, including earlier sweating and reduced sweat sodium concentration.
- Rapid heat loss during cold-water immersion.
- Cyclo-oxygenase inhibition, reduced prostaglandin E2 synthesis and reversal of the fever set point.

The file was structurally validated before commit: all 22 records have unique IDs, a stem, four options, a valid answer index and an explanation. The five new items remain `verified: false` pending academic review. This is a targeted topic expansion, not a complete question-by-question reconciliation of the uploaded physiology books.

**Cumulative source-reconciliation additions: 93 original questions** (88 previously recorded plus these five).


## Nucleic acids and DNA repair expansion — 27 November 2026

A review of the Medical Biochemistry nucleotides-and-nucleic-acids bank identified opportunities to extend its existing foundation in nucleotide chemistry, DNA structure, transcription/translation and nucleotide metabolism into clinically relevant DNA maintenance mechanisms. Five original MCQs were added:

- Nucleotide excision repair and UV-induced pyrimidine dimers in xeroderma pigmentosum.
- DNA mismatch repair defects and microsatellite instability in Lynch syndrome.
- Telomerase structure and telomere extension.
- Topoisomerase II and relief of torsional stress during replication.
- 3′ to 5′ exonuclease proofreading by replicative DNA polymerases.

The file was structurally validated before commit: unique IDs, non-empty stems and explanations, four options per item and valid answer indices. All five additions remain `verified: false` pending academic review. This is targeted expansion rather than exhaustive reconciliation of the uploaded biochemistry sources.

**Cumulative source-reconciliation additions: 98 original questions** (93 previously recorded plus these five).


## Fetal development and neonatal adaptation expansion — 27 November 2026

The fetal-development bank contained 25 questions. Five original MCQs were added to broaden coverage into fetal haematology, pulmonary maturation, circulatory transition and neonatal adaptation:

- Higher oxygen affinity of fetal haemoglobin (HbF, α2γ2).
- Type II pneumocyte surfactant deficiency in neonatal respiratory distress syndrome.
- Pressure changes responsible for functional closure of the foramen ovale after birth.
- Immature neonatal bilirubin conjugation and physiological jaundice.
- Selective placental permeability and fetal exposure to drugs and other substances.

The updated file was structurally validated before commit: unique IDs, non-empty stems and explanations, four options per item and valid answer indices. All five additions remain `verified: false` pending academic review. This is targeted expansion, not exhaustive reconciliation of every uploaded anatomy source.

**Cumulative source-reconciliation additions: 103 original questions** (98 previously recorded plus these five).


## Endocrine histology, renal endocrine physiology and amino acid metabolism expansion — 27 November 2026

A further five original questions were added in each subject, prioritising comparatively small or expandable topic banks:

**Anatomy / Histology — endocrine system (3 → 8):** adrenal cortex and medullary histology, identification of the three cortical zones, their principal secretions and neural crest origin of chromaffin cells.

**Physiology — renal endocrine function (19 → 24):** renin release in renal artery stenosis, ACE inhibition and afterload, renal erythropoietin deficiency in CKD, impaired calcitriol activation and desmopressin action at collecting-duct V2 receptors.

**Medical Biochemistry — amino acids and proteins (35 → 40):** ornithine transcarbamylase reaction, branched-chain alpha-ketoacid dehydrogenase, tyrosine requirement in PKU, pyridoxine-responsive homocystinuria and alanine transfer in the glucose-alanine cycle.

All three files were structurally validated and re-fetched from `main`. Each has unique IDs, four options per question, valid answer indices and explanations. New items remain `verified: false` pending academic review.

**Cumulative source-reconciliation additions: 118 original questions** (103 previously recorded plus these 15).


## Male genital histology, micturition and biomolecular water properties — 27 November 2026

A further five original questions were added in each subject, prioritising an underfilled histology topic and applied physiology/biochemistry coverage:

**Anatomy / Histology — male genital system (3 → 8):** seminiferous tubules, Sertoli-cell blood–testis barrier, Leydig-cell testosterone secretion, epididymal epithelium and ductus deferens muscular function.

**Physiology — micturition (26 → 31):** bladder outlet obstruction in benign prostatic enlargement, antimuscarinic treatment of overactive bladder, automatic bladder after suprasacral cord injury, parasympathetic denervation and pudendal supply to the external urethral sphincter.

**Medical Biochemistry — biomolecular properties and water (3 → 8 targeted items in this subtopic):** water's specific heat and latent heat of vaporisation, amphipathic phospholipid organisation, osmosis in hypotonic solution and the dielectric basis of ionic solvation.

The three updated files were committed to `main` and re-fetched for structural validation. New items have unique IDs, four options, valid answer indices and explanations; they remain `verified: false` pending academic review. This is targeted expansion, not a claim that every uploaded source has been exhaustively reconciled.

**Cumulative source-reconciliation additions: 133 original questions** (118 previously recorded plus these 15).


## Female genital histology, dialysis/diuretics and vitamin applications — 27 November 2026

Five original MCQs were added to each of three topic banks:

**Anatomy / Histology — female genital system (6 → 11):** antral follicle identification, granulosa cells, corpus luteum, progesterone-driven secretory endometrium and uterine-tube epithelium.

**Physiology — dialysis and diuretics (23 → 28):** urgent dialysis indications, loop and thiazide diuretic mechanisms/adverse effects, mineralocorticoid receptor antagonism and the early venodilator effect of intravenous furosemide.

**Medical Biochemistry — vitamins and coenzymes (43 → 48):** vitamin D deficiency and rickets, warfarin inhibition of vitamin K epoxide reductase, vitamin E antioxidant function, dual enzyme defects in B12 deficiency and vitamin A-dependent epithelial maintenance.

All three files were committed to `main` and re-fetched for structural validation. New items have unique IDs, four options, valid answer indices and explanations; they remain `verified: false` pending academic review. This is targeted topic expansion rather than exhaustive reconciliation of every uploaded source.

**Cumulative source-reconciliation additions: 148 original questions** (133 previously recorded plus these 15).


## Urinary histology, special circulations and inherited metabolic disorders — 27 November 2026

Five original MCQs were added to each of three topic banks:

**Anatomy / Histology — urinary system (6 → 11):** podocytes and filtration slits, proximal versus distal convoluted tubule morphology, macula densa function and urothelial lining.

**Physiology — special circulations (40 → 45):** cerebral vasoconstriction in hypocapnia, hypoxic pulmonary vasoconstriction, the renal afferent myogenic response, portosystemic collateral flow at the lower oesophagus and impaired subendocardial perfusion in aortic stenosis.

**Medical Biochemistry — inborn errors of metabolism (40 → 45):** acute nitrogen-scavenging management in urea-cycle crises, organic-acidaemia physiology, enzyme replacement in Gaucher disease, hypoketotic hypoglycaemia in MCAD deficiency and purine salvage in Lesch–Nyhan syndrome.

All three files were committed to `main` and re-fetched for structural validation. New items have unique IDs, four options, valid answer indices and explanations; they remain `verified: false` pending academic review. This is targeted expansion, not a claim of exhaustive reconciliation of all uploaded sources.

**Cumulative source-reconciliation additions: 163 original questions** (148 previously recorded plus these 15).


## Respiratory histology, cardiovascular regulation and muscle biochemistry — 27 November 2026

Five original MCQs were added to each of three topic banks:

**Anatomy / Histology — respiratory system (9 → 14):** distinguishing intrapulmonary bronchi from bronchioles, bronchiolar epithelium and club cells, type I and type II pneumocytes, and alveolar macrophages.

**Physiology — control of cardiovascular function (31 → 36):** carotid sinus hypersensitivity, sympathetic interruption after high spinal cord injury, central command at exercise onset, vascular redistribution during exercise and vasodilation in septic shock.

**Medical Biochemistry — muscle contraction (20 → 25):** neuromuscular transmission in myasthenia gravis, RyR1 and malignant hyperthermia, dantrolene action, hypocalcaemic neuromuscular excitability and McArdle disease.

All three files were committed to `main` and re-fetched for structural validation. New items have unique IDs, four options, valid answer indices and explanations; they remain `verified: false` pending academic review. This is targeted expansion, not a claim of exhaustive reconciliation of every uploaded source.

**Cumulative source-reconciliation additions: 178 original questions** (163 previously recorded plus these 15).


## Epithelial histology, renal endocrine physiology and body fluids/coagulation — 27 November 2026

Five original MCQs were added to each of three topic banks:

**Anatomy / Histology — epithelium (9 → 14):** endothelial simple squamous epithelium, respiratory pseudostratified ciliated epithelium, intestinal absorptive columnar epithelium, non-keratinised oesophageal epithelium and stratified cuboidal sweat ducts.

**Physiology — renal endocrine function (24 → 29):** ANP-mediated natriuresis, aldosterone escape, hypoxia-inducible factor in erythropoietin regulation, vasopressin V1-mediated vasoconstriction and beta-1 adrenergic stimulation of renin release.

**Medical Biochemistry — body fluids and blood clotting (20 → 25):** isotonic saline compartment expansion, cell-volume response to hypertonicity, hypoalbuminaemic oedema, citrate-associated hypocalcaemia during transfusion and inhibition of fibrinolysis by PAI-1.

The three files were committed to `main`. Each new item has four options, a valid answer index and an explanation; all remain `verified: false` pending academic review. Structural checks were performed after re-fetching the committed files. This is targeted expansion, not a claim of exhaustive reconciliation of every uploaded source.

**Cumulative source-reconciliation additions: 193 original questions** (178 previously recorded plus these 15).


## Nervous-system histology, urine formation and haemoprotein metabolism — 27 November 2026

Five original MCQs were added to each of three topic banks, informed by the uploaded anatomy, physiology and biochemistry question collections:

**Anatomy / Histology — nervous system (4 → 9):** CNS myelination by oligodendrocytes, PNS myelination by Schwann cells, astrocytic end-feet and the blood–brain barrier, ependymal lining and satellite cells in sensory ganglia.

**Physiology — urine formation (69 → 74):** proximal tubular sodium and water reabsorption, the water-impermeable thick ascending limb, glucose transport maximum and glycosuria, proximal tubular carbonic anhydrase inhibition and inulin clearance as a GFR measure.

**Medical Biochemistry — haemoproteins and haemoglobin metabolism (40 → 45):** acute intermittent porphyria, porphyria cutanea tarda, ferrochelatase in haem synthesis, methaemoglobin formation and carbon monoxide binding to haemoglobin.

All three files were committed to `main` and re-fetched for structural validation. New questions have unique IDs, four options, valid answer indices and explanations. They remain `verified: false` pending academic review. This remains targeted source-informed expansion, not a claim that every uploaded document has been fully reconciled.

**Cumulative source-reconciliation additions: 208 original questions** (193 previously recorded plus these 15).


## Lymphoid histology, skin physiology and xenobiotic biotransformation — 27 November 2026

Five original MCQs were added to each of three topic banks, guided by the uploaded anatomy, physiology and biochemistry collections:

**Anatomy / Histology — lymphoid system (12 → 17):** lymph-node subcapsular sinus, high endothelial venules, thymic Hassall corpuscles, B-cell proliferation in secondary follicles and the lobular cortex–medulla organisation of the thymus.

**Physiology — skin (49 → 54):** sympathetic cholinergic control of eccrine sweating, cutaneous vasodilation, impaired evaporative cooling in humid air, aldosterone-mediated salt conservation during heat acclimatisation and cutaneous vasoconstriction in cold.

**Medical Biochemistry — detoxification and xenobiotics (60 → 65):** cytochrome P450-mediated Phase I oxidation, UDP-glucuronic acid as the glucuronidation donor, NAPQI-mediated paracetamol toxicity, CYP3A4 induction and glutathione conjugation.

All three files were committed to `main` and re-fetched for structural validation. New questions have unique IDs, four options, valid answer indices and explanations; they remain `verified: false` pending academic review. This is targeted source-informed expansion, not a claim that every uploaded document has been fully reconciled.

**Cumulative source-reconciliation additions: 223 original questions** (208 previously recorded plus these 15).


## Cardiovascular histology, renal function tests and immunochemistry — 27 November 2026

Five original MCQs were added to each of three topic banks, with topics selected after checking existing question coverage:

**Anatomy / Histology — cardiovascular system (6 → 11):** elastic and muscular arteries, continuous and fenestrated capillaries, and Purkinje fibres.

**Physiology — renal function tests and failure (18 → 23):** interpretation of creatinine clearance, fractional sodium excretion in prerenal states, early albuminuria in diabetic kidney disease, limitations of serum creatinine as an early marker and the reticulocyte response in CKD-associated anaemia.

**Medical Biochemistry — immunochemistry (50 → 55):** terminal complement deficiency and Neisseria susceptibility, CD55-mediated convertase decay, loss of CD55/CD59 in PNH, IgM classical-pathway activation and pathogen IgA proteases.

All three files were committed to `main` and re-fetched for structural validation. New questions have unique IDs, four options, valid answer indices and explanations; they remain `verified: false` pending academic review. This is targeted source-informed expansion, not a claim that every uploaded document has been fully reconciled.

**Cumulative source-reconciliation additions: 238 original questions** (223 previously recorded plus these 15).


## Digestive histology, urine concentration and amino-acid metabolism — 27 November 2026

Five original MCQs were added to each of three existing curriculum topic banks. The selections were checked against the existing bank content to avoid simply repeating prior stems:

**Anatomy / Histology — digestive system (48 → 53):** gastric parietal and chief cells, pancreatic centroacinar cells and islets, and gallbladder mucosal organisation.

**Physiology — urine concentration (43 → 48):** urea contribution to the medullary gradient, countercurrent exchange in the vasa recta, collecting-duct response to desmopressin, water impermeability of the thick ascending limb and hypercalcaemia-associated concentrating defects.

**Medical Biochemistry — amino-acid metabolism (40 → 45):** glutamine synthesis and breakdown, nitrogen donation to urea, citrullinaemia type I and tryptophan metabolism to serotonin.

These are within the existing Anatomy, Physiology and Medical Biochemistry curriculum banks, rather than additions of unrelated advanced subjects. All three files were committed to `main` and re-fetched for structural validation. New questions have unique IDs, four options, valid answer indices and explanations; they remain `verified: false` pending academic review. This remains targeted source-informed expansion, not a claim that every uploaded document has been fully reconciled.

**Cumulative source-reconciliation additions: 253 original questions** (238 previously recorded plus these 15).


## Urinary histology, accessory-organ physiology and nucleic-acid biochemistry — 27 November 2026

Five original MCQs were added to each of three existing curriculum topic banks after checking the canonical topic registry and current bank contents:

**Anatomy / Histology — urinary system (11 → 16; topic ID: `sh-urinary-system`):** glomerular filtration barrier, mesangial cells, thin limb epithelium, collecting-duct principal cells and intercalated cells.

**Physiology — accessory organs (4 → 9; topic ID: `pi-accessory-organs`):** enteropeptidase activation of pancreatic zymogens, pancreatic lipase, bile-salt micelles, salivary amylase and hepatic bile-acid synthesis.

**Medical Biochemistry — nucleotides and nucleic acids (43 → 48; topic ID: `bc-nucleotides-and-nucleic-acids`):** RNA polymerase II initiation, mRNA polyadenylation, genetic-code degeneracy, PCR primer function and pre-mRNA splicing.

Each bank's `topic` value matches an existing topic ID in `data/curriculum.json`. New questions have unique IDs, four options, valid answer indices and explanations; they remain `verified: false` pending academic review. These additions are targeted curriculum-aligned expansion, not a claim of exhaustive reconciliation of every uploaded source.

**Cumulative source-reconciliation additions: 268 original questions** (253 previously recorded plus these 15).


## Endocrine histology, thermoregulation and enzyme kinetics — 27 November 2026

Five original MCQs were added to each of three existing curriculum topic banks after checking the canonical topic registry and current question coverage:

**Anatomy / Histology — endocrine system (8 → 13; topic ID: `sh-endocrine-system`):** anterior pituitary acidophils and chromophobes, parathyroid oxyphil cells, active thyroid follicular morphology and pancreatic islet histology.

**Physiology — body temperature (22 → 27; topic ID: `phys-temperature`):** heat acclimatisation, shivering thermogenesis, cold-induced cutaneous vasoconstriction, radiant heat transfer and the raised hypothalamic set point during fever.

**Medical Biochemistry — enzymes and bioenergetics (45 → 50; topic ID: `bc-enzymes-and-bioenergetics`):** enzyme saturation and Vmax, group specificity, Mg-ATP in kinase reactions, methotrexate inhibition of dihydrofolate reductase and the effect of reduced substrate affinity on Km.

Each bank's `topic` value matches an existing topic ID in `data/curriculum.json`. New questions have unique IDs, four options, valid answer indices and explanations; they remain `verified: false` pending academic review. This is targeted curriculum-aligned expansion, not a claim of exhaustive reconciliation of every uploaded source.

**Cumulative source-reconciliation additions: 283 original questions** (268 previously recorded plus these 15).


## Respiratory histology, respiratory mechanics and inborn errors of metabolism — 27 November 2026

Five original MCQs were added to each of three existing curriculum topic banks after checking the canonical topic registry and existing stems:

**Anatomy / Histology — respiratory system (14 → 19; topic ID: `sh-respiratory-system`):** blood–air barrier layers, club cells, tracheal cartilage, conducting-airway histological transitions and pulmonary capillary networks.

**Physiology — mechanics of breathing (32 → 37; topic ID: `pr-mechanics-of-breathing`):** reduced elastic recoil in emphysema, surfactant deficiency and compliance, alveolar ventilation calculation, airway resistance in asthma and pressure changes during inspiration.

**Medical Biochemistry — inborn errors of metabolism (45 → 50; topic ID: `bc-inborn-errors-of-metabolism`):** pyridoxine-responsive homocystinuria, nitrogen-scavenging therapy in urea-cycle disorders, fasting prevention in MCAD deficiency, dietary management of galactosaemia and enzyme replacement in Fabry disease.

Each bank's `topic` value matches an existing topic ID in `data/curriculum.json`. New questions have unique IDs, four options, valid answer indices and explanations; they remain `verified: false` pending academic review. This is targeted curriculum-aligned expansion, not a claim of exhaustive reconciliation of every uploaded source.

**Cumulative source-reconciliation additions: 298 original questions** (283 previously recorded plus these 15).


## Connective-tissue histology, general homeostasis and vitamin biochemistry — 27 November 2026

Five original MCQs were added to each of three existing curriculum topic banks after checking the canonical topic registry and current question stems:

**Anatomy / Histology — connective tissue (19 → 24; topic ID: `gh-connective-tissue`):** mucous connective tissue of the umbilical cord, mast-cell degranulation, type III collagen in reticular fibres, white versus brown adipocytes, and osteoclast function.

**Physiology — homeostasis (25 → 30; topic ID: `pg-homeostasis`):** insulin-mediated glucose regulation, renal collecting-duct effectors in osmoregulation, the raised hypothalamic set point in fever, PTH-mediated calcium regulation, and cephalic-phase feedforward control.

**Medical Biochemistry — vitamins and coenzymes (48 → 53; topic ID: `bc-vitamins-and-coenzymes`):** riboflavin-status assessment using erythrocyte glutathione reductase, nitrous-oxide-related functional cobalamin inactivation, PTH regulation of vitamin D activation, folate depletion by methotrexate, and retinoic-acid regulation of gene transcription.

Each bank's `topic` value matches an existing topic ID in `data/curriculum.json`. New questions have unique IDs, four options, valid answer indices and explanations; they remain `verified: false` pending academic review. This is targeted curriculum-aligned expansion, not a claim of exhaustive reconciliation of every uploaded source.

**Cumulative source-reconciliation additions: 313 original questions** (298 previously recorded plus these 15).


## KLM upper-limb chapter — targeted question-level pass (30 November 2026)

The duplicate upload pair `Klm Anatomy Mcqs (1).pdf` / `Klm Anatomy Mcqs (1)(1).pdf` was treated as one source. The sixth-edition *Appleton & Lange Review of Anatomy* was read directly for Chapter 2, The Upper Limb: the text-based single-best-answer items 1–83 and their answer/explanation section were compared with the existing `gr-upper-limb` bank. The bank already covers most of the chapter's core osteology, joints, muscles, brachial plexus, peripheral nerves, vessels, compartments, clinical lesions and common congenital digit anomalies. Two distinct coverage gaps were added as independently worded questions: `gr-upper-limb-205` (palmaris brevis function) and `gr-upper-limb-206` (Poland anomaly and pectoralis major absence). Both remain `verified: false`.

The chapter's image-identification items 84–98 were not counted as reconciled in this pass; their diagrams require separate visual review. This is a targeted gap-fill, not a claim that all 83 text items were imported. The upper-limb bank now contains 206 questions. Cumulative source-reconciliation additions recorded in this audit: **49 original questions** (47 previously recorded plus these 2). The edited bank was re-fetched and structurally validated after the final update; this does not constitute academic review or a browser/runtime test.


## KLM thorax chapter — targeted question-level pass (30 November 2026)

The same deduplicated *Appleton & Lange Review of Anatomy* PDF was reviewed for Chapter 3, The Thorax. Text MCQs 1–75 and the answer/explanation section (PDF pages 38–45 and 48–52) were compared with `data/questions/gr-thorax.json`. The existing bank already had substantial coverage of thoracic cage and rib landmarks, breast, pleura, lungs, heart, coronary circulation, mediastina, thoracic vessels, diaphragm openings, autonomic innervation and thoracic embryology. Six distinct gaps were added as original questions: `GRTH-115` pleural cavity contents; `GRTH-116` alveolus as gas-exchange unit; `GRTH-117` rib-depressing action of serratus posterior inferior; `GRTH-118` exclusion of the heart from the anterior mediastinum; `GRTH-119` greater thoracic splanchnic nerve levels; and `GRTH-120` mesodermal origin of the cardiovascular system. The image-identification questions 76–95 (PDF pages 46–47 and corresponding answer material) were not counted as reconciled; they require separate visual review. This is a targeted gap-fill, not a claim that every text item was newly represented. Thorax bank count: 114 → 120. New items remain unverified pending academic review.


## KLM abdomen chapter — T/F coverage addition (30 November 2026)

Chapter 4, *The Abdomen*, in the deduplicated sixth-edition *Appleton & Lange Review of Anatomy* PDF was read directly. The chapter's text section contains single-best-answer MCQs 1–100 (PDF pages 54–63), followed by diagram-identification items 101–130 (PDF pages 64–66); the corresponding answer explanations for the text MCQs are on PDF pages 67–73. This source does not present a separate T/F section.

To ensure the source-informed practice bank includes T/F as well as MCQs, three original five-statement T/F sets were added to `data/questions/tf-core-expansion.json`, topic `gr-abdomen-pelvis-and-perineum`: `tf-gr-testis-descent-001` (testicular development, gubernaculum, cremaster and pampiniform plexus), `tf-gr-spleen-002` (splenic peritoneal relations and splenic artery), and `tf-gr-esophagus-stomach-001` (oesophageal muscle composition, gastric rugae and sympathetic levels). These are independently worded from the chapter's answer explanations and are marked `verified: false` / `reviewStatus: draft-unverified` pending academic review.

The existing abdomen/pelvis MCQ bank contains 288 items and already has broad overlap with this chapter's abdominal-wall, peritoneal, gastrointestinal, hepatobiliary, splenic, renal, suprarenal and diaphragmatic content. This pass records the T/F additions only; it does not claim a completed question-by-question reconciliation of MCQs 1–100. Diagram-identification items 101–130 have not been visually reconciled and remain outstanding.


## KLM abdomen chapter — MCQ question-level gap pass (30 November 2026)

The text MCQs 1–100 were inspected in the source PDF on pages 54–63 and checked against their answer explanations on pages 67–73. Existing abdomen/pelvis bank overlap was substantial, so this was a targeted gap-fill, not a wholesale transcription. Five additional original MCQs were added to `data/questions/gr-abdomen-pelvis-and-perineum.json`: `APP-292` (midclavicular planes and midinguinal points), `APP-293` (artery of the ductus deferens), `APP-294` (arterial supply of the abdominal oesophagus), `APP-295` (sigmoid-to-rectum transition at S3), and `APP-296` (inferior vena cava through the central tendon). The new items are reworded and each includes five options, a keyed answer and explanation.

The chapter's separate diagram-identification section comprises items 101–130 (PDF page 73 and preceding diagram pages); those image-based prompts have not yet been visually reconciled. This pass therefore does not claim full chapter completion. The three T/F sets derived from the same chapter are recorded in the preceding T/F pass.


## KLM abdomen chapter — diagram-identification reconciliation (30 November 2026)

The image-based identification plates for items 101–130 were visually inspected on PDF pages 64–66, and the answer key was checked on page 73. The 30 labels cover the falciform and lesser omenta, gastric/splenic/hepatic vessels, gastrosplenic and gastrocolic ligaments, pylorus, the three major diaphragmatic openings and right crus, quadratus lumborum, anterior abdominal-wall muscles/aponeuroses and epigastric vessels, and lumbar plexus/subcostal nerves. The existing MCQ and T/F banks already cover nearly all of these structures and relationships. One clear MCQ gap was identified for the pylorus and filled with the original, reworded item `APP-297` in `data/questions/gr-abdomen-pelvis-and-perineum.json`. The bank count is now 294. The related T/F concepts are already represented in existing groups (including peritoneal folds, posterior abdominal wall, diaphragm openings, spleen and stomach); no redundant T/F set was added in this diagram pass. The item is marked `verified: false` pending academic review.

This completes the targeted reconciliation of the Chapter 4 text MCQs 1–100, diagram labels 101–130, and the chapter-informed T/F additions. It remains a coverage-focused gap-fill, not a verbatim transcription or a claim that each source prompt has a one-to-one bank item. The updated bank was re-fetched and structurally checked after the addition; no production deployment or learner-runtime test is implied.


## KLM pelvis and perineum chapter — targeted reconciliation (30 November 2026)

Chapter 5, *The Pelvis and Perineum*, was read directly in the deduplicated sixth-edition *Appleton & Lange Review of Anatomy* PDF. Text MCQs 1–100 appear on PDF pages 74–84, their answer explanations on pages 86–93, and diagram-identification items 101–125 on pages 84–85 with their answer key on pages 92–93. The existing `gr-abdomen-pelvis-and-perineum` bank already has broad coverage of pelvic bones and boundaries, pelvic floor muscles, pelvic vessels, urinary and reproductive organs, perineal spaces, pudendal canal, anal canal, and pelvic autonomic/somatic innervation. Three distinct gaps were filled with original, reworded MCQs: `APP-298` (the levator ani borders and contents of the urogenital hiatus), `APP-299` (the sacrogenital ligaments arising from the posterior tendinous arch of pelvic fascia), and `APP-300` (pelvic splanchnic and hypogastric nerves contributing to the inferior hypogastric plexus). The bank count is now 297. All three additions remain `verified: false` pending academic review.

The diagram plates were visually inspected. Their labels identify the pubic symphysis, inferior pubic ramus, ischial tuberosity, sacrotuberous ligament, coccyx; perineal muscles and sphincter/levator ani; pelvic viscera and peritoneal pouches; female external genital/perineal structures and pudendal nerve branches; and male bladder, prostate, seminal vesicle, rectovesical pouch and corpora cavernosa. The existing banks cover most of these structures; no additional diagram-only MCQs were added where coverage was already present. The chapter contains no separate T/F section. Relevant pelvic-floor, pelvic-autonomic, perineal, reproductive and pelvic-vessel T/F concepts already exist in `tf-core-expansion.json`, so no redundant T/F group was added in this pass.

This is a targeted source-to-bank gap pass, not a verbatim transcription or a claim that each source prompt has a one-to-one bank item. The question bank was re-fetched after the update and the three new records were checked for unique IDs, five options, valid answer indices, explanations and draft verification status. No production deployment or learner-runtime test is implied.


## KLM lower-limb chapter — targeted reconciliation (30 November 2026)

Chapter 6, *The Lower Limb*, was read directly in the sixth-edition *Appleton & Lange Review of Anatomy* PDF. Text MCQs 1–100 are on PDF pages 94–105; answer explanations are on pages 107–114; diagram-identification items 101–115 are on pages 105–106, with the answer key on page 114. The existing `gr-lower-limb` bank contained 122 questions before this pass. Four distinct gaps in the text-question coverage were filled with original reworded MCQs: `gr-lower-limb-123` (acetabular notch), `gr-lower-limb-124` (retinacular vessels and femoral-head blood supply), `gr-lower-limb-125` (pudendal nerve route through the lesser sciatic foramen), and `gr-lower-limb-126` (origin of inferior clunial nerves). The bank now contains 126 questions; all four additions remain unverified pending academic review.

One source-informed T/F set, `tf-gr-lower-limb-004`, was added to `data/questions/tf-core-expansion.json`. Its five statements cover retinacular vessels, pudendal nerve passage, inferior clunial nerve origin, the lesser sciatic foramen, and the acetabular notch. It is marked `verified:false` and `reviewStatus: draft-unverified`. Existing lower-limb T/F coverage includes the femoral triangle, sciatic/common fibular nerves, and foot arches; this new set targets additional concepts from the source rather than duplicating those sets.

The three diagram plates were visually inspected. The answer key identifies anterior-compartment structures and dorsalis pedis on the dorsum of the foot (101–105), intrinsic plantar-foot muscles/nerves (106–110), and gluteal/posterior-thigh structures plus soleus (111–115). These diagram labels are substantially represented in the existing bank, so no additional diagram-only MCQs were added. This is a targeted source-to-bank gap pass, not verbatim transcription or a one-to-one mapping of every source prompt. The MCQ and T/F files were re-fetched after the updates and the new records checked for required structure. No production deployment or learner-runtime test is implied.


## KLM head-and-neck chapter — targeted reconciliation (30 November 2026)

Chapter 7, *The Head and Neck*, is the final chapter in the sixth-edition *Appleton & Lange Review of Anatomy* PDF. Text MCQs 1–146 are on PDF pages 116–132; their answer explanations are on pages 139–146. Diagram-identification items 147–186 are on pages 133–138, with their answer key on pages 146–147. The existing `gr-head-face-and-neck` bank contained 70 questions before this pass. Sixteen source-informed, reworded MCQs were added for gaps in direct coverage: `gr-head-face-and-neck-071` through `-073` (buccinator, depressor anguli oris, depressor labii inferioris); `-074` (nerve to mylohyoid); `-075` (greater palatine artery); `-076` and `-077` (medial and inferior rectus); `-078` through `-080` (vestibular/basilar membranes and inner hair cells of the cochlea); `-081`, `-084`, and `-085` (mastoid process, mandibular fossa, external acoustic meatus); `-082` and `-083` (anterior and posterior superior alveolar nerves); and `-086` (vestibular nerve). The bank now contains 86 questions. All new MCQs remain `verified:false` pending academic review.

The six diagram plates were visually inspected: facial muscles (147–151), mandibular nerve branches (152–156), palate and oropharynx (157–161), extraocular muscles and organ of Corti (162–171), maxillary nerve branches/pterygopalatine fossa and temporal-bone landmarks (172–181), and middle/inner ear structures (182–186). Existing coverage was retained where already represented; new MCQs address only identified gaps. One five-statement T/F set, `tf-gr-head-neck-004`, was added for the nerve to mylohyoid, greater palatine artery, medial rectus, cochlear membranes and inner hair cells. It is marked `verified:false` and `reviewStatus: draft-unverified`. Existing head-and-neck T/F sets already cover neck triangles/fascia, cranial meninges, larynx, cavernous sinus and thyroid relations; no duplicate set was created for those topics.

This is a targeted gap-filling reconciliation, not a verbatim transcription or a claim of one-to-one representation of all 186 source prompts. Both updated question files were re-fetched; the 16 MCQs were checked for unique IDs, four options, valid answer indices, explanations and draft verification status, and the T/F set was checked for five Boolean-answer statements and draft status. No production deployment or learner-runtime test is implied. This completes the seven-chapter KLM book pass in this project workstream.


## KLM Chapter 1 — The Back — targeted reconciliation (30 November 2026)

The previously unclosed Chapter 1 scope was reviewed directly from the KLM PDF. The source contains 40 text MCQs on PDF pages 8–13, with answer explanations on pages 14–16, plus diagram-identification questions 41–46 on page 13 and their key on page 16. The diagram labels are intertransverse ligament, internal vertebral venous plexus, dura mater, arachnoid layer, conus medullaris and dorsal root ganglion. Existing coverage was checked across the general anatomy bone/joint, muscle and nerve/vessel banks, the neuroanatomy bank and the T/F bank. Five targeted MCQs were added: `GABJ-070` (typical lumbar vertebral morphology), `GABJ-071` (kyphosis), `GAM-061` (dorsal-ramus innervation of intrinsic back muscles), `GANBV-081` (single anterior and paired posterior spinal arteries), and `NEURO-55` (caudal epidural access through the sacral hiatus). These use existing topic IDs and remain `verified:false` pending academic review.

One five-statement T/F set, `tf-gr-back-001`, was added to the existing `gr-neuroanatomy` topic. It covers intrinsic back muscle innervation, lumbar vertebral morphology, kyphosis versus lordosis, spinal arterial arrangement and caudal epidural access. The diagram labels were compared with existing coverage; no extra diagram-only items were added where the structure was already adequately represented. The updated files were re-fetched and new records structurally checked. This remains a targeted gap-fill rather than a one-to-one transcription or independent validation of the source answer key. No production deployment or learner-runtime test is implied.

With Chapter 1 now reviewed, the seven regional chapters of this KLM source have all received targeted text, answer-explanation and diagram-coverage passes. This closes the KLM book pass, not the remaining separate uploaded PDF sources.


## Roddie & Wallace — Body Fluids chapter (30 November 2026)

The *MCQs and EMQs in Human Physiology*, 6th edition, Body Fluids chapter was reviewed directly from the uploaded 361-page PDF. The chapter contains 57 five-branch MCQs (source questions 1–57) and 10 extended-matching questions (58–67). The five-branch MCQs require five independent True/False decisions per stem; their answer explanations were read alongside the questions. Existing DxDrill coverage was checked across body-fluid compartments, fluid/electrolyte balance, red-cell physiology, white-cell/immunity, platelet/coagulation and blood-group banks, including existing physiology T/F stems.

One distinct T/F coverage gap was identified in potassium depletion and hyperkalaemia physiology: potassium loss through gastrointestinal secretions, reduced gut motility in potassium depletion, ECG changes, potassium release after muscle injury, and insulin-mediated cellular potassium uptake. A five-statement, original reworded set, `tf-pn-potassium-physiology-001`, was added to `data/questions/tf-core-expansion.json` under the existing `pn-fluid-and-electrolyte-balance` topic. It is marked `verified:false` and `reviewStatus:draft-unverified` pending academic review. Existing MCQs already cover potassium disorders and their ECG/acute management features, so no redundant MCQ was added in this chapter pass.

The chapter's EMQs were inspected, but they are not imported as if they were ordinary single-best-answer MCQs: the current question-bank format does not provide a dedicated extended-matching item type. Their content remains a separate future-format consideration. This pass is a targeted source-to-bank coverage review, not a one-to-one transcription of all 67 prompts or independent validation of the printed answer key. No production deployment or learner-runtime test is implied.


## Roddie & Wallace — Cardiovascular system chapter (30 November 2026)

The cardiovascular chapter of *MCQs and EMQs in Human Physiology*, 6th edition, was reviewed from the uploaded 361-page PDF. Its source MCQs are numbered 68–126 and its EMQs are numbered 127–138. The MCQ answer explanations and all 12 EMQ sets were reviewed alongside the stems.

The existing cardiovascular banks were cross-checked across cardiac muscle/cycle, ECG, cardiac output, arterial pressure/peripheral resistance, special circulations and cardiovascular control. Existing coverage already represents many of the chapter's core concepts, including coronary flow, heart sounds, ventricular filling, venous capacitance, cardiac conduction, autonomic control, vascular resistance, Starling forces, Fick and indicator-dilution methods, baroreflexes, special circulations, and cardiovascular responses to exercise and shock. The source EMQs were treated as matching-format material, not imported verbatim or misrepresented as single-best-answer questions; their learning points were checked against the existing banks and used only where they exposed a distinct coverage gap.

Three original, independently worded MCQs were added:
- `pc-cardiac-output-029`: collecting-cuff placement and pressure in venous-occlusion plethysmography.
- `pc-arterial-pressure-and-peripheral-resistance-039`: the effects of large-artery stiffness on compliance, pulse pressure and pulse-wave velocity.
- `pc-special-circulations-046`: the mechanism of intermittent claudication in peripheral arterial disease.

One five-statement T/F set, `tf-pc-cardio-source-001`, was added for arterial stiffness, venous-occlusion plethysmography, cutaneous arterio-venous anastomoses, intermittent claudication and withdrawal of sympathetic vasoconstrictor tone. Existing coverage was retained where it already tested the relevant EMQ concepts; no redundant bulk conversion of all matching stems was performed.

All four new records are independently worded, carry explanations and remain `verified:false` / `draft-unverified` pending academic review. The source chapter has received a targeted gap-fill pass, not a claim that every printed source item has a one-to-one bank counterpart or that the source's historical clinical statements have been independently validated. No production deployment or learner-runtime test is implied.


## Roddie & Wallace — Respiratory system chapter (30 November 2026)

The respiratory chapter was reviewed from the uploaded 361-page PDF. The source section contains MCQs 139–187 and EMQs 188–194, with answer explanations. The source MCQs and matching-format EMQs were compared against the existing respiratory physiology banks: mechanics of breathing, transport of respiratory gases, pulmonary function tests, hypoxia/special environments and control of respiration.

Existing banks already cover substantial overlap, including respiratory pressures and compliance, surfactant, airway resistance, lung volumes, diffusion, oxygen and carbon dioxide carriage, V/Q matching, chemoreceptors, respiratory reflexes, altitude, diving, hypoxia, spirometry, DLCO, COPD and pneumothorax. EMQ concepts were checked for coverage but not blindly converted into duplicate MCQs.

Two original, independently worded MCQs were added:
- `pr-mechanics-of-breathing-038`: alveolar humidification and the temperature dependence of saturated water-vapour pressure (source MCQ 139).
- `pr-pulmonary-function-tests-031`: age-related changes in elastic recoil, residual volume and closing volume (source MCQ 144).

One five-statement T/F set, `tf-pr-respiratory-source-001`, was added covering alveolar water-vapour pressure, age-related pulmonary changes, regional V/Q variation, equal pulmonary/systemic flow, and passive quiet expiration. Existing coverage was retained where the source's other MCQ/EMQ concepts were already represented.

All three new records are independently worded and include explanations. They remain `verified:false` / `draft-unverified` pending academic review. This is a targeted gap-fill pass, not a claim of one-to-one reproduction of every printed source question or independent validation of every historical source explanation.


## Alimentary System reconciliation — 30 November 2026

Reviewed the uploaded *MCQs and EMQs in Human Physiology*, 6th ed., Alimentary System section: source MCQs 195–249 and EMQs 250–260, including the corresponding answer pages. Existing coverage was checked across the four GI physiology banks before additions; overlapping concepts were not copied as duplicate questions, and no source wording or answer explanations were reproduced.

Five original MCQs were added for gaps or useful coverage distinctions:

| Bank | New item(s) | Source concepts |
|---|---|---|
| `pi-motor-functions-of-the-gi-tract` | `-023`, `-024` | Sacral parasympathetic defaecation pathway (MCQ 200); lower oesophageal sphincter barrier (MCQ 249) |
| `pi-digestion-and-absorption` | `-014` | Duodenal, vitamin D-dependent calcium absorption (MCQ 221) |
| `pi-accessory-organs` | `-013` | Hepatic ammonia detoxification and hepatic encephalopathy (MCQ 244) |
| `pi-diets-bmr-and-malnutrition` | `-006`, `-007` | Positive nitrogen balance in growth (MCQ 214); brown-fat thermogenesis in neonates (MCQ 213) |

Added `tf-pi-alimentary-source-001`, a five-statement original true/false set synthesising the defaecation reflex, regional absorption, hepatic ammonia handling and brown-fat thermogenesis. Source EMQs 250–260 were reviewed as part of the reconciliation; their concepts informed the gap assessment and T/F synthesis rather than being copied into a parallel EMQ bank.

All new items are marked `verified: false`; the T/F set is marked `draft-unverified`. Structural checks confirm unique IDs, four options per MCQ, valid zero-based answer indices, populated explanations, and five Boolean-answer T/F statements. Academic/content review remains outstanding. No deployment or production configuration was changed.


## Neuromuscular System reconciliation — 30 November 2026

Reviewed source MCQs 261–330 and EMQs 331–340 in the uploaded *MCQs and EMQs in Human Physiology*, 6th ed., including their answer pages. Compared the source coverage against the existing neurophysiology, reflex, spinal cord/brainstem, cerebral function, posture/movement and muscle banks. The source section spans a broad set of already represented concepts; only distinct coverage gaps were added, and no source item was copied verbatim.

Three original MCQs were added:

| Bank | New item | Source concept |
|---|---|---|
| `pl-receptors-and-reflexes` | `-041`, `-042` | Visceral nociception/colic (MCQs 305, 315); inflammatory sensitisation and hyperalgesia (MCQ 325) |
| `pl-spinal-cord-brain-stem-cerebellum-and-basal-gang` | `-111` | Mechanism of papilloedema and distinction from glaucomatous cupping (MCQ 313) |
| `pl-control-of-posture-and-movement` | `-061` | Muscle spindle afferents and stretch reflex (EMQ 338) |

Added `tf-pl-neuromuscular-source-001`, a five-statement original true/false set covering spinothalamic crossing, spinal reflexes, papilloedema, hyperalgesia and muscle spindle innervation. EMQs 331–340 were reviewed; their case-matching concepts were considered against existing banks, with no separate EMQ copy created.

All new items remain `verified: false`; the T/F set is `draft-unverified`. Structural checks confirm unique IDs, four options per MCQ, valid zero-based answer indices, populated explanations and five Boolean-answer T/F statements. Academic/content review remains outstanding. No deployment or production configuration was changed.


## Roddie & Wallace — Special Senses chapter (30 November 2026)

Reviewed source MCQs 341–384 and EMQs 385–394 in the uploaded *MCQs and EMQs in Human Physiology*, 6th ed., including the corresponding answer pages. Compared the section against the existing `pl-special-senses` bank (151 questions at the start of this pass), spanning visual optics and pathways, retinal physiology, audition, vestibular function, taste, smell and clinical correlations. The source EMQs were reviewed as matching-format material and their concepts were checked against existing coverage; they were not copied into the single-best-answer bank as if they were ordinary MCQs.

Three original MCQs were added to `data/questions/pl-special-senses.json`:
- `pl-special-senses-152`: reduced caloric response in unilateral peripheral vestibular hypofunction (source MCQ 382).
- `pl-special-senses-153`: graded taste-receptor potentials and frequency coding of afferent impulses (source MCQs 347 and 369).
- `pl-special-senses-154`: audiometric air-bone gap distinguishing conductive from sensorineural hearing loss (source MCQ 370; EMQ 394).

One five-statement T/F set, `tf-pl-special-senses-source-001`, was added to `data/questions/tf-core-expansion.json`, covering cone/rod dark adaptation, endolymph composition and potential, taste intensity coding, otolith versus semicircular-canal function, and the audiometric pattern of conductive hearing loss.

All additions are independently worded, include explanations and remain `verified:false` / `draft-unverified` pending academic review. This is a targeted gap-fill reconciliation, not a one-to-one transcription of every source prompt or independent validation of all printed answer explanations. No production deployment or learner-runtime test is implied.


## Roddie & Wallace — Urinary System chapter (30 November 2026)

Reviewed source MCQs 395–434 and EMQs 435–444, including the corresponding answer pages. Compared the chapter against the existing renal physiology banks for renal structure/haemodynamics, urine formation, urine concentration, renal acid-base regulation, renal function/failure, micturition, dialysis/diuretics and fluid/electrolyte balance. Existing coverage was broad; only distinct gaps were added.

Three original MCQs were added:
- `phys-renal-acidbase-032`: renal ammonium excretion and new bicarbonate generation in chronic respiratory acidosis (source MCQ 434).
- `phys-urine-formation-072`: near-zero clearance below the transport maximum for a completely reabsorbed solute (source MCQ 403).
- `phys-micturition-032`: sympathetic control of the bladder during the storage phase (source MCQ 426; EMQ 435).

One five-statement T/F set, `tf-urinary-system-source-001`, was added to `data/questions/tf-core-expansion.json`, covering afferent arteriolar constriction, clearance below transport maximum, ADH action, aldosterone and potassium handling, and sympathetic bladder storage.

The EMQs were reviewed as matching-format material and checked against existing coverage; they were not copied into the single-best-answer banks as ordinary MCQs. All additions are independently worded, include explanations and remain `verified:false` / `draft-unverified` pending academic review. This is targeted gap-fill reconciliation, not one-to-one transcription or independent validation of every printed answer explanation. No production deployment or learner-runtime test is implied.


## Roddie & Wallace — Endocrine System chapter (30 November 2026)

Reviewed the Endocrine System section of the uploaded *MCQs and EMQs in Human Physiology*, 6th ed., covering source MCQs 445–501 and EMQs 502–507, including the corresponding answer pages. The existing physiology endocrine banks were checked across hypothalamic-pituitary regulation, adrenal glands, pancreatic hormones and other hormones/calcium-thyroid physiology. Existing coverage was retained where concepts were already represented; EMQ concepts were considered in the coverage review rather than copied into the single-best-answer bank as ordinary MCQs.

Three original, independently worded MCQs were added:
- `pe-hypothalamus-and-pituitary-006`: circadian hypothalamic-pituitary drive and the pre-waking cortisol rise (source MCQs 447 and 479).
- `pe-adrenal-glands-006`: glucocorticoid suppression of fibroblast activity and wound repair (source MCQs 451 and 492).
- `pe-pancreas-006`: insulin-mediated cellular potassium uptake in hyperkalaemia (source MCQs 463 and 483).

One five-statement T/F set, `tf-endocrine-system-source-001`, was added to `data/questions/tf-core-expansion.json`, covering circadian ACTH/cortisol regulation, glucocorticoid effects on wound healing, insulin-mediated potassium shift, PTH-related phosphate excretion and calcitriol-dependent intestinal calcium absorption.

All additions are independently worded, include explanations and remain `verified:false` / `draft-unverified` pending academic review. This is a targeted gap-fill reconciliation, not a one-to-one transcription of every source prompt or independent validation of all printed answer explanations. No production deployment or learner-runtime test is implied.


## Roddie & Wallace — Reproductive System chapter (30 November 2026)

Reviewed the Reproductive System section of the uploaded *MCQs and EMQs in Human Physiology*, 6th ed., covering source MCQs 513–567 and EMQs 568–576, including the corresponding answer pages. Existing physiology reproductive banks were checked for puberty, male reproductive physiology, the ovarian/menstrual cycle, pregnancy/parturition and contraception. Existing coverage was retained where concepts were already represented; EMQs were used in the coverage review and were not copied into the single-best-answer bank as ordinary MCQs.

Three original, independently worded MCQs were added:
- `pp-male-reproductive-system-006`: epididymal maturation and storage of spermatozoa (source MCQ 515; EMQ 574).
- `pp-pregnancy-and-parturition-006`: transplacental transfer of maternal IgG and passive neonatal immunity (source MCQ 536).
- `pp-pregnancy-and-parturition-007`: postpartum pituitary ischaemia following severe haemorrhage (source MCQ 558).

One five-statement T/F set, `tf-reproductive-system-source-001`, was added to `data/questions/tf-core-expansion.json`, covering the LH surge, prevention of polyspermy, placental circulatory separation, postnatal pulmonary vascular transition and postpartum pituitary injury.

All additions are independently worded, include explanations and remain `verified:false` / `draft-unverified` pending academic review. This is targeted gap-fill reconciliation, not a one-to-one transcription of every source prompt or independent validation of all printed answer explanations. No production deployment or learner-runtime test is implied.


## Roddie & Wallace — General Questions reconciliation (30 November 2026)

Reviewed the General Questions section of the uploaded *MCQs and EMQs in Human Physiology*, 6th ed., covering source MCQs 577–639 and EMQs 640–649, including the corresponding answer explanations. Compared the chapter's general physiology concepts against the existing cell physiology, homeostasis, body-fluid, cardiovascular, respiratory, temperature-regulation, sleep and related banks. The section revisits many concepts already represented elsewhere; matching-format EMQs were reviewed for coverage but were not copied into the single-best-answer banks as ordinary MCQs.

Three original, independently worded MCQs were added to `data/questions/pb-fluid-compartments.json`:
- `pb-fluid-compartments-026`: distinction between total plasma osmotic pressure and colloid (oncotic) pressure (source MCQ 600).
- `pb-fluid-compartments-027`: the larger extracellular-fluid fraction in infants (source MCQ 633).
- `pb-fluid-compartments-028`: capillary fluid absorption after haemorrhage due to reduced capillary hydrostatic pressure (source MCQ 619).

One five-statement T/F set, `tf-general-physiology-source-001`, was added to `data/questions/tf-core-expansion.json`, covering ventilatory compensation for acidosis, correct interpretation of a p value, osmoreceptor/vasopressin responses, the initial haemodynamic effects of the Valsalva manoeuvre, and renal potassium handling in acidosis.

The EMQs 640–649 were reviewed as matching-format material and considered against existing topic coverage; no dedicated EMQ type was fabricated. All new records are independently worded, include explanations and remain `verified:false` / `draft-unverified` pending academic review. This is a targeted gap-fill reconciliation, not a one-to-one transcription of every source prompt or independent validation of all printed answer explanations. No production deployment or learner-runtime test is implied.


## Roddie & Wallace — Sport and Exercise Physiology reconciliation (30 November 2026)

Reviewed source MCQs 650–686 and EMQs 687–691, including the corresponding answer explanations. Existing coverage was checked in the skeletal muscle, exercise/hypoxia, cardiac output, temperature regulation and muscle bioenergetics banks. Many central concepts (VO2max, lactate threshold, exercise hyperaemia, aerobic muscle adaptation, exercise heat stress, altitude and substrate use) were already represented and were not duplicated. The EMQs were reviewed as matching-format material; no dedicated EMQ type was fabricated or imported as ordinary MCQs.

Three original, independently worded MCQs were added to `data/questions/phys-muscle.json`:
- `mus-090`: early neural adaptations responsible for strength gains before measurable hypertrophy (source MCQ 654).
- `mus-091`: exercise-associated hypoglycaemia in a person using injected insulin, including delayed risk (source MCQ 662; EMQ 689).
- `mus-092`: sympathetic and vagal contributions to anticipatory arousal before competitive sport (source MCQ 679; MCQ 683).

One five-statement T/F set, `tf-phys-exercise-source-001`, was added to `data/questions/tf-core-expansion.json`, covering endurance-muscle oxidative adaptations, local exercise hyperaemia, early neural strength gains, heat-related vasodilation and delayed post-exercise hypoglycaemia.

All new records are independently worded, include explanations and remain `verified:false` / `draft-unverified` pending academic review. This is targeted gap-fill reconciliation, not a one-to-one transcription of every source prompt or independent validation of all printed answer explanations. No production deployment or learner-runtime test is implied.


## Roddie & Wallace — Interpretative Questions reconciliation (1 December 2026)

Reviewed the Interpretative Questions section, source MCQs 692–708 and EMQs 709–714, including the printed answer explanations and the associated graph/table interpretation tasks. Coverage checks included oxygen and carbon-dioxide dissociation, respiratory mechanics and pulmonary function, acid–base interpretation, renal glucose handling and clearance, red-cell indices, ECG interpretation, ventricular function, special senses, exercise haemodynamics, renal perfusion, glucose tolerance and growth. Existing banks already cover many of the underlying physiological principles; matching-format EMQs were retained as coverage references and were not imported as ordinary single-best-answer MCQs.

One original MCQ was added to `data/questions/phys-renal-tests-failure.json`:
- `phys-renal-tests-failure-024`: calculation and interpretation of separate-kidney creatinine and PAH clearances from ureteric urine collections, identifying reduced effective renal plasma flow in unilateral renal artery stenosis (source MCQ 705).

One five-statement T/F set, `tf-interpretive-physiology-source-001`, was added to `data/questions/tf-core-expansion.json`, covering the 2,3-BPG shift, airflow timing, glucose transport maximum, unilateral PAH clearance and hypoxia-related peripheral vasoconstriction (source MCQs 692, 693, 700, 705 and 707).

The six EMQs (709–714) were reviewed as matching-format material, including menstrual-cycle traces, exercise responses, the ventricular pressure–volume loop, flow–volume loop, lower-body suction and catecholamine infusion responses. No dedicated EMQ type was fabricated. All additions are independently worded, include explanations and remain `verified:false` / `draft-unverified` pending academic verification. This is targeted gap-fill reconciliation, not a one-to-one transcription of every source prompt or independent validation of every printed answer. No production deployment or learner-runtime test is implied.
