-- FUHSO U20 Pioneer Set Medical Biochemistry MB Part I, 29 July 2026.
-- Scanned source: two pages. Header says 2022/2023 academic session; printed sitting date is 29 July 2026.
-- Preserve discrepancy for institutional confirmation. All answers are provisional, not official keys.
-- Draft-only import; rights pending; no live-bank records or publication changes.
begin;
do $$
declare cid uuid; ids uuid[] := '{}'; q uuid; r record; n integer;
begin
 if exists(select 1 from public.library_collections where source_reference='FUHSO-BCHM-MB-2026-07-29-U20') then
   raise exception 'Source already imported; inspect existing collection. No changes made.';
 end if;
 insert into public.library_collections(collection_type,title,cohort_label,academic_year,session_label,sitting_date,subject_id,source_attribution,source_reference,provenance_notes,rights_status,audience_scope,status)
 values('mb','U20 Pioneer Set · Medical Biochemistry MB Part I · 29 July 2026','U20 Pioneer Set','2022/2023','First Set','2026-07-29','biochemistry',
 'Federal University of Health Sciences, Otukpo (FUHSO), College of Medicine, Department of Medical Biochemistry',
 'FUHSO-BCHM-MB-2026-07-29-U20',
 'Scanned two-page essay paper. Header states MBBS First Professional Examination 2022/2023 Academic Session (First Set), while the printed sitting date is 29 July 2026. Both details are preserved; confirm discrepancy with institution. Paper I: Essay; 3 hours; answer all questions. AI-authored provisional study aids, not official keys.',
 'pending','all_authenticated','draft') returning id into cid;
 for r in select * from (values
 (1,'Q1','1. (a) Briefly discuss the beta oxidation of fatty acids and its energetics (ATP Yield) (7 marks). (b) Write the reaction for the conversion of pyruvate into acetyl CoA and name any five enzymes in the TCA Cycle (7 marks). (c) Structurally differentiate nucleotides from nucleosides (6 marks).','bc-metabolism-of-biomolecules'),
 (2,'Q2','2. (a) Each amino acid is defined by a three-nucleotide sequence called the triplet codon. Show how a total of 64 (4 × 4 × 4) possible codons codes for the 20 commonly existing amino acids, indicating the start and stop codons (8 marks). (b) Exhaustively describe the following: (i) Point Mutation (ii) Frameshift mutation (iii) Nonsense mutation (iv) Mismatch repair and (v) Nucleotide excision repair (12 marks).','ba-molecular-biology'),
 (3,'Q3','3. (a) Cyclic-AMP integrates the regulation of glycogen metabolism: Discuss (7 marks). (b) Using necessary illustration discuss the importance of the Cori cycle during vigorous exercise (5 marks). (c) Briefly explain the side effects of haloperidol in the tuberoinfundibular pathway in the management of schizophrenia (3 marks). (d) Briefly illustrate using relevant diagram the effect of stress on the heart and liver through the hypothalamopituitary adrenal axis (5 marks).','bc-metabolism-of-biomolecules'),
 (4,'Q4','4. (a) Hyperuricemia is a common metabolic disorder associated with increased purine nucleotide catabolism. Discuss the biochemical basis and clinical implications of hyperuricemia in humans (5 marks). (b) Describe the biochemical basis of ammonia toxicity, its effects on the central nervous system, the role of the blood-brain barrier in hyperammonemia, and the clinical manifestations observed in affected patients (5 marks). (c) Oxidative deamination of glutamate in the mitochondria produces α-ketoglutarate, ammonium (NH₄⁺), and reduced NAD(P)H. Discuss the metabolic fates and clinical significance of these products in the body (5 marks). (d) With reference to Phase I and Phase II reactions, discuss the process of biotransformation, emphasizing the functional relevance of each phase to xenobiotic detoxification and elimination (5 marks).','bc-metabolism-of-biomolecules'),
 (5,'Q5','5. (a) Discuss the role of insulin in the regulation of glucose uptake and blood glucose homeostasis, and hence differentiate between the pathophysiological basis of Type 1 and Type 2 diabetes mellitus (5 marks). (b) Briefly discuss the various nutritional states (3 marks). (c) What is the relevance of nutritional assessment? (2 marks). (d) What is Protein Energy Malnutrition (PEM) (2 marks). (e) Outline four (4) symptoms each of the types PEM (6 marks). (f) As a medical student, suggest possible management and prevention of PEM (2 marks).','ba-nutrition-vitamin-and-mineral-metabolism')
 ) x(ord,label,prompt,topic)
 loop
  insert into public.library_items(collection_id,sort_order,item_format,prompt,subject_id,topic_id,source_item_label,status)
  values(cid,r.ord,'essay',r.prompt,'biochemistry',r.topic,r.label,'draft') returning id into q;
  ids:=array_append(ids,q);
 end loop;
 insert into public.library_answers(item_id,answer_kind,body,source_attribution,author_label,status) values
 (ids[1],'proposed_model',$a$**QUESTION 1 — PROVISIONAL MODEL ANSWER (not an official key)**

**(a) Beta-oxidation of fatty acids and its energetics (7 marks)**

Beta-oxidation is the mitochondrial pathway that removes successive two-carbon units from fatty acyl-CoA, yielding acetyl-CoA, NADH and FADH₂.

**Activation and transport:** Fatty acid is activated by acyl-CoA synthetase using ATP → AMP + PPi (two ATP equivalents). Long-chain acyl groups enter the matrix through the carnitine shuttle: CPT-I forms acyl-carnitine, the translocase carries it across the inner membrane, and CPT-II regenerates acyl-CoA. Malonyl-CoA inhibits CPT-I.

**Four recurring reactions:**
1. Acyl-CoA dehydrogenase oxidises the fatty acyl-CoA, producing FADH₂ and a trans double bond.
2. Enoyl-CoA hydratase adds water.
3. 3-hydroxyacyl-CoA dehydrogenase oxidises the hydroxyl group, producing NADH.
4. β-ketothiolase cleaves the molecule with CoA, releasing acetyl-CoA and an acyl-CoA shortened by two carbons.

For an even-chain saturated fatty acid with n carbons, cycles = n/2 − 1 and acetyl-CoA = n/2. Each cycle produces one NADH and one FADH₂.

**Palmitate (C16:0) ATP yield using modern P/O ratios:** Seven cycles yield 7 NADH + 7 FADH₂ = 28 ATP (2.5 + 1.5 per pair); eight acetyl-CoA yield 8 × 10 = 80 ATP in the TCA cycle. Gross = 108 ATP; activation costs 2 ATP equivalents; **net = 106 ATP**. Older texts using 3 ATP/NADH and 2 ATP/FADH₂ quote 129 ATP net. State the convention used.

**(b) Pyruvate to acetyl-CoA and five TCA-cycle enzymes (7 marks)**

Overall reaction: Pyruvate + CoA-SH + NAD⁺ → Acetyl-CoA + CO₂ + NADH + H⁺.

The mitochondrial pyruvate dehydrogenase complex catalyses irreversible oxidative decarboxylation. E1 is pyruvate dehydrogenase (TPP); E2 is dihydrolipoyl transacetylase (lipoamide; transfers acetyl to CoA); E3 is dihydrolipoyl dehydrogenase (FAD; regenerates oxidised lipoamide using NAD⁺). Cofactors: TPP (B1), lipoate, CoA (B5), FAD (B2), NAD⁺ (B3). NADH and acetyl-CoA inhibit; phosphorylation by PDH kinase inactivates and PDH phosphatase activates.

Any five TCA enzymes: citrate synthase; aconitase; isocitrate dehydrogenase; α-ketoglutarate dehydrogenase; succinyl-CoA synthetase; succinate dehydrogenase; fumarase; malate dehydrogenase.

**(c) Structural difference between nucleotides and nucleosides (6 marks)**

A nucleoside is a nitrogenous base (purine or pyrimidine) linked to ribose or deoxyribose by a β-N-glycosidic bond; it has no phosphate. Examples: adenosine, guanosine, cytidine, uridine, thymidine. A nucleotide is a nucleoside with one or more phosphate groups, commonly at the 5′ carbon; examples include AMP, ADP, ATP and dTMP.

| Feature | Nucleoside | Nucleotide |
|---|---|---|
| Components | Base + pentose | Base + pentose + phosphate |
| Phosphate | Absent | One or more |
| Examples | Adenosine, cytidine | AMP, ATP, dGMP |
| Function | Nucleotide precursor | DNA/RNA monomer; energy and signalling roles |

The defining structural difference is phosphate.$a$,'dxdrill-import:FUHSO-BCHM-MB-2026-07-29-U20:v1:answer','AI-authored provisional answer · not official','draft'),
 (ids[2],'proposed_model',$b$**QUESTION 2 — PROVISIONAL MODEL ANSWER (not an official key)**

**(a) The 64 codons, 20 amino acids, start and stop codons (8 marks)**

A codon is a three-nucleotide mRNA sequence. With four possible bases (A, U, G, C) at each position, the number of triplets is 4 × 4 × 4 = **64**. Of these, **61 are sense codons** specifying the 20 standard amino acids and **three are stop codons**: UAA, UAG and UGA. **AUG** is the usual start codon and specifies methionine (formyl-methionine in prokaryotes). The code is degenerate: several codons can specify the same amino acid (e.g. leucine, serine and arginine each have six codons). It is read 5′→3′ in a non-overlapping frame and is nearly universal, with some exceptions such as mitochondria. Thus, 64 triplets do not encode 64 amino acids: synonymous codons account for the excess and three triplets terminate translation.

**(b) Mutations and DNA repair (12 marks)**

**(i) Point mutation:** A change affecting one nucleotide/base pair. Substitution may be a transition (purine↔purine or pyrimidine↔pyrimidine) or transversion (purine↔pyrimidine). Coding substitutions may be silent (same amino acid), missense (different amino acid) or nonsense (stop codon). Single-base insertion/deletion is also sometimes included in broad point-mutation usage.

**(ii) Frameshift mutation:** Insertion/deletion of bases in a coding region in a number not divisible by three shifts the reading frame, altering downstream codons and often creating a premature stop. Insertions/deletions in multiples of three do not shift the frame.

**(iii) Nonsense mutation:** A substitution converts an amino-acid codon into UAA, UAG or UGA (mRNA), causing premature termination and often a truncated/non-functional protein. Some affected transcripts undergo nonsense-mediated decay.

**(iv) Mismatch repair (MMR):** Corrects mispaired bases that escape polymerase proofreading, particularly after replication. Repair proteins recognise the mismatch, identify the newly synthesised strand, excise a segment containing the error, DNA polymerase resynthesises it using the parental strand, and ligase seals the nick. Bacterial proteins include MutS/MutL (and MutH in the classical pathway); eukaryotes use MSH and MLH/PMS homologues. Defects cause microsatellite instability and are associated with Lynch syndrome.

**(v) Nucleotide excision repair (NER):** Removes bulky, helix-distorting lesions such as UV-induced pyrimidine dimers and chemical adducts. Damage is recognised, DNA is locally unwound, endonucleases cut on both sides, the damaged oligonucleotide is removed, DNA polymerase fills the gap and ligase seals it. Human NER defects cause xeroderma pigmentosum with UV sensitivity and increased skin-cancer risk. MMR repairs mismatches; NER removes bulky damaged stretches.$b$,'dxdrill-import:FUHSO-BCHM-MB-2026-07-29-U20:v1:answer','AI-authored provisional answer · not official','draft'),
 (ids[3],'proposed_model',$c$**QUESTION 3 — PROVISIONAL MODEL ANSWER (not an official key)**

**(a) cAMP in glycogen metabolism (7 marks)**

Glucagon (especially liver) or adrenaline binds a G-protein-coupled receptor, activates Gs, and stimulates adenylyl cyclase. Adenylyl cyclase converts ATP to cAMP. cAMP activates protein kinase A (PKA) by binding its regulatory subunits.

PKA phosphorylates and activates phosphorylase kinase, which converts glycogen phosphorylase b to active phosphorylase a. Glycogen phosphorylase releases glucose-1-phosphate from glycogen; in liver it can ultimately become free glucose for blood release, while muscle uses glucose-6-phosphate in glycolysis. PKA also phosphorylates and inhibits glycogen synthase. Thus glycogenolysis rises and glycogenesis falls.

Phosphodiesterase converts cAMP to 5′-AMP; GTP hydrolysis switches off Gs and protein phosphatase 1 reverses phosphorylation. Insulin promotes dephosphorylation and glycogen synthesis.

**(b) Cori cycle during vigorous exercise (5 marks)**

Muscle glucose → glycolysis → pyruvate → lactate (LDH regenerates NAD⁺ so glycolysis continues) → blood → liver → pyruvate → gluconeogenesis → glucose → blood → muscle.

Importance: regenerates NAD⁺ in muscle; supports rapid ATP production when oxidative capacity is insufficient; transports lactate to liver; recycles lactate carbon into glucose; helps maintain blood glucose. The liver expends about six high-energy phosphate bonds to make glucose from two lactates, while muscle gains two ATP from glucose-to-lactate glycolysis.

**(c) Haloperidol in the tuberoinfundibular pathway (3 marks)**

Dopamine from hypothalamic tuberoinfundibular neurons normally inhibits prolactin release from anterior pituitary lactotrophs through D₂ receptors. Haloperidol blocks D₂ receptors, removing this inhibition and causing hyperprolactinaemia. Effects include galactorrhoea, amenorrhoea/menstrual disturbance, infertility, reduced libido or erectile dysfunction, and sometimes gynaecomastia. These endocrine effects differ from extrapyramidal effects of nigrostriatal D₂ blockade.

**(d) Stress effects on heart and liver through HPA axis (5 marks)**

Diagram: Stress → hypothalamic CRH (± AVP) → anterior pituitary ACTH → adrenal cortex (zona fasciculata) → cortisol; cortisol provides negative feedback to hypothalamus and pituitary.

Liver: cortisol promotes gluconeogenic enzyme expression and supports glucose production; it mobilises amino-acid substrates and acts permissively with glucagon/adrenaline. Heart/circulation: cortisol maintains vascular responsiveness to catecholamines and supports blood pressure. Acute sympathetic-adrenal adrenaline/noradrenaline increase heart rate, contractility and cardiac output; these catecholamine effects are coordinated with, but are not the HPA hormonal sequence itself. Chronic excess cortisol is associated with hypertension and adverse cardiometabolic risk.$c$,'dxdrill-import:FUHSO-BCHM-MB-2026-07-29-U20:v1:answer','AI-authored provisional answer · not official','draft'),
 (ids[4],'proposed_model',$d$**QUESTION 4 — PROVISIONAL MODEL ANSWER (not an official key)**

**(a) Hyperuricemia: biochemical basis and clinical implications (5 marks)**

Human purine degradation ends in uric acid. Adenine/guanine nucleotides are degraded through nucleosides and bases to hypoxanthine and xanthine; xanthine oxidoreductase converts hypoxanthine to xanthine and xanthine to uric acid. Hyperuricemia results from reduced renal urate excretion (common) or increased production (e.g. high cell turnover, tumour lysis, some enzyme defects). Renal impairment, dehydration, diuretics, purine-rich diet, fructose and alcohol may contribute. Monosodium urate crystals cause gouty arthritis and tophi; uric-acid stones and urate nephropathy may occur. Hyperuricemia is associated with metabolic syndrome, hypertension and CKD, but association alone does not prove causation.

**(b) Ammonia toxicity, CNS, BBB and manifestations (5 marks)**

Ammonia is produced by amino-acid/nitrogen metabolism and normally converted to urea in the liver; extrahepatic tissues incorporate it into glutamine. In hyperammonemia, NH₃ can cross the BBB and NH₄⁺/glutamine transport also contributes. Astrocytic glutamine synthetase converts glutamate + NH₃ + ATP to glutamine. Excess glutamine causes osmotic astrocyte swelling and cerebral oedema. Consumption of glutamate and α-ketoglutarate disrupts neurotransmission and TCA-cycle energy metabolism. The BBB is selective, not an absolute barrier to ammonia. Manifestations include vomiting, irritability, confusion, lethargy, altered behaviour, asterixis (especially hepatic encephalopathy), seizures, cerebral oedema, coma and death. Causes include liver failure, portosystemic shunting and urea-cycle defects.

**(c) Fates/significance of glutamate oxidative deamination products (5 marks)**

Mitochondrial glutamate dehydrogenase catalyses: glutamate + NAD(P)⁺ + H₂O ⇌ α-ketoglutarate + NH₄⁺ + NAD(P)H + H⁺.

- **α-Ketoglutarate:** enters TCA cycle for energy; can be transaminated back to glutamate; supplies carbon skeletons. Its depletion during excessive ammonia handling can impair energy metabolism.
- **NH₄⁺:** hepatic urea cycle converts nitrogen to urea for renal excretion; extrahepatic tissues transport nitrogen as glutamine or alanine. Excess causes hyperammonemia and neurotoxicity.
- **NAD(P)H:** NADH supplies electrons to respiratory chain/ATP production; NADPH supports reductive biosynthesis and antioxidant defence. The enzyme can use NAD⁺ or NADP⁺ depending on tissue/metabolic context.

**(d) Phase I and Phase II xenobiotic biotransformation (5 marks)**

Biotransformation converts drugs/foreign compounds into metabolites that are often more water-soluble and easier to eliminate, mainly in liver but also intestine, kidney and other tissues.

**Phase I (functionalisation):** oxidation, reduction and hydrolysis; cytochrome P450 enzymes are major oxidation catalysts, with esterases and other enzymes also involved. These reactions introduce/expose groups such as –OH, –NH₂, –SH or –COOH. They may inactivate, activate a prodrug or create a reactive/toxic metabolite; Phase I is not invariably detoxification.

**Phase II (conjugation):** couples parent compound or Phase I metabolite to a polar endogenous group. Examples: glucuronidation (UDP-glucuronic acid), sulfation (PAPS), glutathione, acetylation, methylation and amino-acid conjugation. Conjugation commonly increases solubility and promotes renal or biliary excretion. Phase II may occur without prior Phase I; bioactivation and enterohepatic recycling are exceptions to simple detoxification/elimination.$d$,'dxdrill-import:FUHSO-BCHM-MB-2026-07-29-U20:v1:answer','AI-authored provisional answer · not official','draft'),
 (ids[5],'proposed_model',$e$**QUESTION 5 — PROVISIONAL MODEL ANSWER (not an official key)**

**(a) Insulin, glucose homeostasis and Type 1 versus Type 2 diabetes (5 marks)**

Insulin is secreted by pancreatic β-cells in response to rising blood glucose. Binding to its receptor tyrosine kinase activates IRS–PI3K–Akt signalling. In skeletal muscle and adipose tissue, insulin promotes GLUT4 translocation to the cell membrane and increases glucose uptake. In liver, glucose entry is largely via GLUT2, while insulin promotes glycogenesis and glycolysis and suppresses gluconeogenesis and glycogenolysis. It promotes lipid/protein synthesis and inhibits lipolysis/proteolysis.

| Feature | Type 1 DM | Type 2 DM |
|---|---|---|
| Primary defect | Autoimmune β-cell destruction | Insulin resistance plus progressive β-cell dysfunction |
| Insulin | Absolute/near-absolute deficiency | Initially normal/high, later inadequate for resistance |
| Usual association | Autoimmune susceptibility; often younger onset, any age possible | Visceral adiposity, family history, inactivity and metabolic risks |
| Treatment basis | Insulin replacement required | Lifestyle and glucose-lowering medicines; insulin may later be required |

Both cause chronic hyperglycaemia and microvascular/macrovascular complications. Type 1 is not caused by sugar intake; Type 2 is not simply absence of insulin.

**(b) Various nutritional states (3 marks)**

Adequate/normal nutrition: intake and utilisation meet requirements and sustain growth/function. Undernutrition: inadequate energy, protein or micronutrients, causing wasting, stunting, underweight or deficiency disease. Overnutrition: excess energy/nutrients, contributing to overweight, obesity and metabolic disease. Specific nutrient excess/deficiency and a double burden can also occur.

**(c) Relevance of nutritional assessment (2 marks)**

Identifies malnutrition and risk, determines severity and possible causes, guides dietary/medical intervention, and monitors growth or response. It uses dietary history, clinical examination, anthropometry (weight, height, BMI, MUAC) and relevant biochemical tests.

**(d) Protein-energy malnutrition (PEM) (2 marks)**

PEM is a spectrum caused by inadequate intake, absorption or utilisation of energy and protein, often with micronutrient deficiency/infection. Classical severe forms are marasmus (severe wasting, loss of fat and muscle, usually no oedema) and kwashiorkor (bilateral pitting oedema, often skin/hair changes, fatty liver and apathy; multifactorial, not explained by protein deficiency alone).

**(e) Four symptoms/signs each of types of PEM (6 marks)**

**Marasmus:** (1) severe wasting and loss of subcutaneous fat; (2) prominent ribs/bony appearance; (3) thin limbs and marked muscle loss; (4) growth failure/very low weight; (5) loose dry skin; (6) recurrent infection or diarrhoea may occur. Oedema is usually absent.

**Kwashiorkor:** (1) bilateral pitting oedema, often starting in feet; (2) puffy/moon face; (3) sparse, easily plucked or depigmented hair/flag sign; (4) flaky-paint dermatosis or pigment changes; (5) hepatomegaly/fatty liver; (6) apathy, irritability, anorexia and growth failure. Marasmus and kwashiorkor can overlap (marasmic-kwashiorkor). Award any four appropriate signs for each type.

**(f) Management and prevention of PEM (2 marks)**

Management: assess/treat hypoglycaemia, hypothermia, dehydration, electrolyte disturbance and infection; use established severe acute malnutrition protocols with cautious stabilisation feeding followed by rehabilitation, micronutrients, monitoring and follow-up. Prevention: exclusive breastfeeding for six months, appropriate complementary feeding thereafter, dietary diversity/food security, safe water and sanitation, immunisation, infection care, growth monitoring and caregiver education.$e$,'dxdrill-import:FUHSO-BCHM-MB-2026-07-29-U20:v1:answer','AI-authored provisional answer · not official','draft');

 insert into public.library_rubric_criteria(item_id,sort_order,criterion,descriptor,marks,status) values
 (ids[1],1,'(a) Beta-oxidation and ATP yield','Definition, activation/carnitine transport, four reactions, products and stated ATP convention.',7,'draft'),
 (ids[1],2,'(b) Pyruvate oxidation and TCA enzymes','Balanced link reaction, PDH complex/cofactors and any five correct TCA enzymes.',7,'draft'),
 (ids[1],3,'(c) Nucleotide versus nucleoside','Structural components, phosphate distinction, examples and comparison.',6,'draft'),
 (ids[2],1,'(a) Codons and genetic code','4³ = 64; 61 sense/3 stop; AUG start; degeneracy and relationship to 20 amino acids.',8,'draft'),
 (ids[2],2,'(b) Mutations and repair','Point, frameshift, nonsense, mismatch repair and nucleotide excision repair.',12,'draft'),
 (ids[3],1,'(a) cAMP/glycogen','GPCR-Gs-adenylyl cyclase-cAMP-PKA; phosphorylase activation, synthase inhibition, termination.',7,'draft'),
 (ids[3],2,'(b) Cori cycle','Muscle lactate, hepatic gluconeogenesis, glucose return and exercise relevance.',5,'draft'),
 (ids[3],3,'(c) Haloperidol','D₂ blockade, prolactin disinhibition and clinical effects.',3,'draft'),
 (ids[3],4,'(d) HPA axis','CRH-ACTH-cortisol, hepatic glucose response, cardiovascular effects and feedback.',5,'draft'),
 (ids[4],1,'(a) Hyperuricemia','Purine degradation, urate production/underexcretion and clinical implications.',5,'draft'),
 (ids[4],2,'(b) Ammonia toxicity','Ammonia handling, astrocyte/CNS effects, BBB and manifestations.',5,'draft'),
 (ids[4],3,'(c) Glutamate deamination','Fates of α-ketoglutarate, ammonium and NAD(P)H.',5,'draft'),
 (ids[4],4,'(d) Biotransformation','Phase I, Phase II, functional significance and elimination.',5,'draft'),
 (ids[5],1,'(a) Insulin and diabetes','Insulin signalling/actions and Type 1 versus Type 2 pathophysiology.',5,'draft'),
 (ids[5],2,'(b) Nutritional states','Adequate nutrition, undernutrition and overnutrition.',3,'draft'),
 (ids[5],3,'(c) Nutritional assessment','Identification, intervention planning and monitoring.',2,'draft'),
 (ids[5],4,'(d) PEM definition','Definition and recognition of classical forms.',2,'draft'),
 (ids[5],5,'(e) PEM signs','Four appropriate signs/features for each of marasmus and kwashiorkor.',6,'draft'),
 (ids[5],6,'(f) PEM management/prevention','Safe management principles and practical prevention.',2,'draft');

 -- 2 MCQs + 2 true/false sets per original essay question; review status remains draft.
 insert into public.library_derivatives(source_item_id,derivative_format,content,generation_method,provenance_notes,review_status) values
 (ids[1],'mcq','{"question":"Which pair of reduced cofactors is produced in one cycle of mitochondrial beta-oxidation?","options":["One NADH and one FADH₂","Two NADH and one ATP","One NADPH and one FADH₂","Two FADH₂ and one NADH"],"answer_index":0,"explanation":"Each cycle has one FAD-dependent and one NAD⁺-dependent oxidation."}'::jsonb,'Adapted from Q1(a)','Provisional source-linked practice; review before release.','draft'),
 (ids[1],'mcq','{"question":"Which statement distinguishes a nucleotide from a nucleoside?","options":["A nucleotide has base, pentose and phosphate group(s)","A nucleoside has phosphate but no sugar","A nucleotide has only base and sugar","A nucleoside has base, sugar and two phosphates"],"answer_index":0,"explanation":"A nucleoside is base plus pentose; phosphate makes it a nucleotide."}'::jsonb,'Adapted from Q1(c)','Provisional source-linked practice; review before release.','draft'),
 (ids[1],'true_false','{"question":"Beta-oxidation and nucleotide structure","statements":[{"text":"Long-chain fatty acyl groups commonly use the carnitine shuttle to enter the mitochondrial matrix.","answer":true,"explanation":"CPT-I, translocase and CPT-II transfer the acyl group."},{"text":"Each beta-oxidation cycle removes a three-carbon unit.","answer":false,"explanation":"Each cycle removes a two-carbon acetyl-CoA unit."},{"text":"Adenosine is a nucleoside.","answer":true,"explanation":"It contains adenine and ribose, without phosphate."}]}'::jsonb,'Adapted from Q1(a,c)','Provisional source-linked practice; review before release.','draft'),
 (ids[1],'true_false','{"question":"Pyruvate oxidation and nucleotide structure","statements":[{"text":"Pyruvate dehydrogenase produces acetyl-CoA, CO₂ and NADH.","answer":true,"explanation":"This is the link reaction."},{"text":"A nucleoside contains phosphate by definition.","answer":false,"explanation":"Phosphate distinguishes nucleotide from nucleoside."},{"text":"Succinate dehydrogenase is a TCA-cycle enzyme.","answer":true,"explanation":"It oxidises succinate to fumarate."}]}'::jsonb,'Adapted from Q1(b,c)','Provisional source-linked practice; review before release.','draft'),
 (ids[2],'mcq','{"question":"What is the usual start codon in mRNA?","options":["AUG","UAA","UGA","UAG"],"answer_index":0,"explanation":"AUG initiates translation and specifies methionine."}'::jsonb,'Adapted from Q2(a)','Provisional source-linked practice; review before release.','draft'),
 (ids[2],'mcq','{"question":"Which repair pathway removes a bulky UV-induced pyrimidine dimer?","options":["Nucleotide excision repair","Mismatch repair","Homologous recombination","Ribosomal proofreading"],"answer_index":0,"explanation":"NER removes bulky helix-distorting DNA lesions."}'::jsonb,'Adapted from Q2(b)(v)','Provisional source-linked practice; review before release.','draft'),
 (ids[2],'true_false','{"question":"Genetic code and mutation","statements":[{"text":"There are 64 possible triplet codons because each of three positions has four possible bases.","answer":true,"explanation":"4 × 4 × 4 = 64."},{"text":"All 64 codons specify standard amino acids.","answer":false,"explanation":"Three are stop codons."},{"text":"A one-nucleotide insertion in a coding region can cause a frameshift.","answer":true,"explanation":"An insertion not divisible by three shifts the reading frame."}]}'::jsonb,'Adapted from Q2(a,b)','Provisional source-linked practice; review before release.','draft'),
 (ids[2],'true_false','{"question":"DNA repair pathways","statements":[{"text":"Mismatch repair corrects replication errors that escape polymerase proofreading.","answer":true,"explanation":"MMR recognises mismatches and replaces the affected new-strand segment."},{"text":"NER is the principal pathway for correcting a single replication mismatch.","answer":false,"explanation":"Mismatch repair corrects mismatches; NER removes bulky lesions."},{"text":"A nonsense mutation may create a premature stop codon.","answer":true,"explanation":"A substitution can convert an amino-acid codon to a stop."}]}'::jsonb,'Adapted from Q2(b)','Provisional source-linked practice; review before release.','draft'),
 (ids[3],'mcq','{"question":"Which enzyme converts ATP to cAMP after Gs activation?","options":["Adenylyl cyclase","Phosphodiesterase","Glycogen synthase","Glycogen phosphorylase"],"answer_index":0,"explanation":"Gs stimulates adenylyl cyclase to produce cAMP."}'::jsonb,'Adapted from Q3(a)','Provisional source-linked practice; review before release.','draft'),
 (ids[3],'mcq','{"question":"Haloperidol blockade of D₂ receptors in the tuberoinfundibular pathway most directly causes:","options":["Increased prolactin","Reduced prolactin","Increased TSH","Reduced cortisol"],"answer_index":0,"explanation":"Dopamine normally inhibits prolactin; D₂ blockade removes this inhibition."}'::jsonb,'Adapted from Q3(c)','Provisional source-linked practice; review before release.','draft'),
 (ids[3],'true_false','{"question":"cAMP, glycogen and Cori cycle","statements":[{"text":"PKA phosphorylation promotes glycogen breakdown and inhibits glycogen synthesis.","answer":true,"explanation":"It activates phosphorylase kinase and inhibits glycogen synthase."},{"text":"The Cori cycle transports muscle-derived lactate to the liver for gluconeogenesis.","answer":true,"explanation":"The liver makes glucose from lactate."},{"text":"The Cori cycle occurs only within skeletal muscle.","answer":false,"explanation":"It links muscle and liver through blood."}]}'::jsonb,'Adapted from Q3(a,b)','Provisional source-linked practice; review before release.','draft'),
 (ids[3],'true_false','{"question":"Haloperidol and HPA axis","statements":[{"text":"Dopamine normally inhibits prolactin secretion through pituitary D₂ receptors.","answer":true,"explanation":"Tuberoinfundibular dopamine restrains lactotroph secretion."},{"text":"The HPA sequence is CRH, ACTH, then adrenal cortical cortisol.","answer":true,"explanation":"This is the core hormonal axis."},{"text":"Cortisol is secreted by the adrenal medulla.","answer":false,"explanation":"Cortisol is produced by the adrenal cortex."}]}'::jsonb,'Adapted from Q3(c,d)','Provisional source-linked practice; review before release.','draft'),
 (ids[4],'mcq','{"question":"Which enzyme converts hypoxanthine to xanthine and xanthine to uric acid?","options":["Xanthine oxidoreductase","Adenosine deaminase","HGPRT","Carbamoyl phosphate synthetase I"],"answer_index":0,"explanation":"Xanthine oxidoreductase catalyses the final oxidative steps of purine breakdown."}'::jsonb,'Adapted from Q4(a)','Provisional source-linked practice; review before release.','draft'),
 (ids[4],'mcq','{"question":"Which Phase II reaction uses UDP-glucuronic acid as its conjugating donor?","options":["Glucuronidation","Sulfation","Acetylation","Oxidation"],"answer_index":0,"explanation":"UDP-glucuronic acid supplies glucuronic acid for conjugation."}'::jsonb,'Adapted from Q4(d)','Provisional source-linked practice; review before release.','draft'),
 (ids[4],'true_false','{"question":"Ammonia and glutamate metabolism","statements":[{"text":"Glutamine synthetase incorporates ammonia into glutamate to form glutamine.","answer":true,"explanation":"This is an important ammonia-detoxification reaction."},{"text":"Excess glutamine in astrocytes can contribute to cerebral swelling in hyperammonemia.","answer":true,"explanation":"Glutamine accumulation contributes to osmotic astrocyte swelling."},{"text":"Alpha-ketoglutarate is not part of the TCA cycle.","answer":false,"explanation":"It is a TCA-cycle intermediate."}]}'::jsonb,'Adapted from Q4(b,c)','Provisional source-linked practice; review before release.','draft'),
 (ids[4],'true_false','{"question":"Purine degradation and biotransformation","statements":[{"text":"Uric acid is the terminal product of purine degradation in humans.","answer":true,"explanation":"Humans lack functional uricase."},{"text":"Phase I biotransformation consists exclusively of conjugation.","answer":false,"explanation":"Phase I includes oxidation, reduction and hydrolysis."},{"text":"Phase II conjugation often increases metabolite water solubility.","answer":true,"explanation":"Conjugation commonly facilitates excretion."}]}'::jsonb,'Adapted from Q4(a,d)','Provisional source-linked practice; review before release.','draft'),
 (ids[5],'mcq','{"question":"Which transporter is insulin-responsive in skeletal muscle and adipose tissue?","options":["GLUT4","GLUT2","GLUT1","SGLT1"],"answer_index":0,"explanation":"Insulin promotes GLUT4 translocation to the plasma membrane."}'::jsonb,'Adapted from Q5(a)','Provisional source-linked practice; review before release.','draft'),
 (ids[5],'mcq','{"question":"Which feature is characteristic of kwashiorkor?","options":["Bilateral pitting oedema","Severe wasting without oedema","Loss of subcutaneous fat alone","Prominent ribs without oedema"],"answer_index":0,"explanation":"Bilateral pitting oedema is a defining feature of kwashiorkor."}'::jsonb,'Adapted from Q5(d,e)','Provisional source-linked practice; review before release.','draft'),
 (ids[5],'true_false','{"question":"Insulin and diabetes","statements":[{"text":"Insulin promotes GLUT4 translocation in skeletal muscle and adipose tissue.","answer":true,"explanation":"This increases glucose uptake in these tissues."},{"text":"Hepatic glucose uptake depends on insulin-induced GLUT4 translocation.","answer":false,"explanation":"Hepatocytes use GLUT2; insulin regulates hepatic metabolism."},{"text":"Type 1 diabetes commonly results from autoimmune beta-cell destruction.","answer":true,"explanation":"This causes absolute or near-absolute insulin deficiency."}]}'::jsonb,'Adapted from Q5(a)','Provisional source-linked practice; review before release.','draft'),
 (ids[5],'true_false','{"question":"Nutritional states and PEM","statements":[{"text":"Marasmus is classically associated with severe wasting and no characteristic nutritional oedema.","answer":true,"explanation":"Marasmus is dominated by loss of fat and muscle."},{"text":"Kwashiorkor may present with pitting oedema and fatty liver.","answer":true,"explanation":"Both are recognised features."},{"text":"Nutritional assessment cannot be used to monitor treatment response.","answer":false,"explanation":"It is used to guide and monitor intervention."}]}'::jsonb,'Adapted from Q5(b-f)','Provisional source-linked practice; review before release.','draft');

 select count(*) into n from public.library_answers a join public.library_items i on i.id=a.item_id where i.collection_id=cid and a.source_attribution='dxdrill-import:FUHSO-BCHM-MB-2026-07-29-U20:v1:answer';
 if n<>5 then raise exception 'Expected 5 proposed answers; found %.',n; end if;
 select count(*) into n from public.library_rubric_criteria rc join public.library_items i on i.id=rc.item_id where i.collection_id=cid;
 if n<>19 then raise exception 'Expected 19 rubric criteria; found %.',n; end if;
 select count(*) into n from public.library_derivatives d join public.library_items i on i.id=d.source_item_id where i.collection_id=cid;
 if n<>20 then raise exception 'Expected 20 derivatives; found %.',n; end if;
end $$;
commit;

-- Expected: 1 draft collection, 5 draft source items, 5 draft answers, 19 rubric criteria, 20 draft derivatives.
select c.id,c.title,c.status,c.rights_status,count(distinct i.id) source_items,count(distinct a.id) proposed_answers,
 count(distinct rc.id) rubric_criteria,count(distinct d.id) practice_derivatives
from public.library_collections c left join public.library_items i on i.collection_id=c.id
left join public.library_answers a on a.item_id=i.id left join public.library_rubric_criteria rc on rc.item_id=i.id
left join public.library_derivatives d on d.source_item_id=i.id
where c.source_reference='FUHSO-BCHM-MB-2026-07-29-U20' group by c.id,c.title,c.status,c.rights_status;

select i.source_item_label,i.topic_id,a.answer_kind,a.status,length(a.body) answer_characters,
 count(distinct rc.id) rubric_criteria,count(distinct d.id) derivatives
from public.library_items i join public.library_collections c on c.id=i.collection_id
left join public.library_answers a on a.item_id=i.id left join public.library_rubric_criteria rc on rc.item_id=i.id
left join public.library_derivatives d on d.source_item_id=i.id
where c.source_reference='FUHSO-BCHM-MB-2026-07-29-U20'
group by i.sort_order,i.source_item_label,i.topic_id,a.answer_kind,a.status,a.body order by i.sort_order;
