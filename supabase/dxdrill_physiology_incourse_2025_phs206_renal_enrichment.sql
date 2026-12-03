-- FUHSO PHS 206 Renal Physiology, Body Fluid Regulation, Skin and Temperature Regulation · 12 May 2025
-- AI-authored proposed answers, qualitative rubrics, MCQ and T/F derivatives.
-- Source-derived scope: five original questions and eleven lettered parts in the supplied photograph.
-- Model answers and derivatives are educational drafts, not official FUHSO answers.
-- Marks are retained in source prompts; rubric criteria do not invent additional allocations.
begin;

do $$
begin
  if not exists (
    select 1 from public.library_collections
    where source_reference='FUHSO-PHYS-INC-2025-05-12-PHS206-RENAL'
      and collection_type='incourse' and status='draft'
  ) then raise exception 'PHS206 source collection missing/not draft; enrichment aborted.'; end if;
  if (select count(*) from public.library_items i join public.library_collections c on c.id=i.collection_id
      where c.source_reference='FUHSO-PHYS-INC-2025-05-12-PHS206-RENAL')<>5
  then raise exception 'Expected five source questions; enrichment aborted.'; end if;
end $$;

with payload as (
 select * from jsonb_to_recordset($payload$
 [
 {"n":1,
 "answer":"**(A) Functions of the skin**\nThe skin forms a protective barrier against mechanical injury, microorganisms, ultraviolet radiation and excessive water loss. It contributes to thermoregulation through sweating and changes in cutaneous blood flow. Sensory receptors detect touch, pressure, pain, vibration and temperature. The skin participates in vitamin D synthesis when ultraviolet B acts on 7-dehydrocholesterol. It provides a limited route for excretion of water, salts and small amounts of urea in sweat. It also contributes to immune defence through barrier cells and immune cells, and serves as a blood reservoir.\n\n**(B) Regulation of body temperature**\nThermoregulation maintains core temperature within a narrow range by balancing heat production and heat loss. Thermoreceptors in the skin detect environmental temperature, while central thermosensitive neurons in the preoptic/anterior hypothalamus monitor blood temperature. The hypothalamus integrates this information and coordinates autonomic, endocrine, somatic and behavioural responses.\nWhen body temperature rises, cutaneous vasodilatation increases transfer of heat from the core to the skin, and eccrine sweating increases evaporative heat loss. Behavioural responses include seeking shade, reducing activity and removing clothing. Evaporation becomes less effective in high humidity. When body temperature falls, cutaneous vasoconstriction reduces heat loss, sweating is inhibited, and shivering generates heat through involuntary skeletal-muscle activity. Non-shivering thermogenesis, especially through sympathetic activation of brown adipose tissue in infants, also contributes. Thyroid hormones and catecholamines influence metabolic heat production over longer periods. Behavioural responses include seeking warmth, adding clothing and increasing activity.\n**Diagram guide:** show skin and core thermoreceptors → hypothalamic integrating centre → (heat) sweating + skin vasodilatation + behavioural cooling; (cold) vasoconstriction + shivering + non-shivering thermogenesis + behavioural warming. Indicate negative feedback as temperature returns towards the set range.",
 "rubric":"(A) Covers protective/barrier, thermoregulatory, sensory, vitamin-D, excretory, immune and blood-reservoir functions. (B) Identifies peripheral and central thermoreceptors, hypothalamic integration, heat-loss responses (sweating and vasodilatation), cold-defence responses (vasoconstriction, shivering and non-shivering thermogenesis), behavioural responses and negative feedback. Diagram labels should match the written explanation.",
 "mcqs":[
 {"question":"Which hypothalamic region is especially important in integrating heat-regulatory responses?","options":["Preoptic/anterior hypothalamus","Posterior pituitary","Mammillary bodies","Lateral geniculate body"],"answer_index":0,"explanation":"The preoptic/anterior hypothalamic area contains important thermosensitive neurons and coordinates heat-loss responses."},
 {"question":"The principal mechanism by which sweating cools the body is:","options":["Conduction","Evaporation","Radiation alone","Vasoconstriction"],"answer_index":1,"explanation":"Evaporation of sweat removes latent heat from the skin."}
 ],
 "tf":[
 {"statement":"Cutaneous vasodilatation helps increase heat loss when body temperature is elevated.","answer":true,"explanation":"It increases skin blood flow and transfer of heat from the core to the body surface."},
 {"statement":"Shivering is a heat-loss response to elevated core temperature.","answer":false,"explanation":"Shivering increases skeletal-muscle heat production during cold exposure."},
 {"statement":"The skin contributes to vitamin D synthesis following ultraviolet B exposure.","answer":true,"explanation":"UVB converts 7-dehydrocholesterol in the skin to previtamin D3."}
 ]},
 {"n":2,
 "answer":"**(A) Reabsorption and secretion in the proximal tubules**\nThe proximal tubule reabsorbs the largest fraction of filtered water and sodium and normally reabsorbs essentially all filtered glucose and amino acids when transport capacity is not exceeded. Its brush-border microvilli provide a large surface area, and basolateral Na+/K+-ATPase maintains a low intracellular sodium concentration that drives secondary active transport. Sodium is reabsorbed with glucose and amino acids by cotransporters, with phosphate and other solutes through specific carriers, and in exchange for hydrogen ions through Na+/H+ exchange. Bicarbonate reabsorption involves filtered bicarbonate combining with secreted H+ in the lumen; carbonic anhydrase facilitates conversion to CO2 and water, CO2 enters the cell, and bicarbonate is reformed and transported into blood. Chloride, potassium, calcium, phosphate and other solutes are reabsorbed by transcellular and paracellular routes. Water follows osmotically, so proximal tubular fluid remains approximately iso-osmotic to plasma.\nThe proximal tubule also secretes substances into the tubular lumen, including H+, ammonium (NH4+), creatinine to a limited extent, and organic acids and bases such as many drugs and metabolites. Ammoniagenesis from glutamine generates NH4+ for excretion and new bicarbonate for the blood, particularly during acidosis. Secretion and reabsorption are regulated by filtered load, transport capacity, hormones and systemic acid-base status.\n\n**(B) Body buffer systems and renal buffer system**\nMajor buffer systems include bicarbonate–carbonic acid, phosphate, proteins (including haemoglobin and plasma proteins), and ammonia/ammonium. Chemical buffers act rapidly to limit changes in pH. The kidneys provide longer-term regulation by reabsorbing filtered bicarbonate, secreting H+ and generating new bicarbonate. Secreted H+ is excreted buffered by filtered phosphate (titratable acid, mainly H2PO4−) and by ammonia, which combines with H+ to form NH4+ trapped in tubular fluid. Renal ammoniagenesis increases during chronic acidosis. The kidney can excrete net acid or, in alkalosis, reduce H+ secretion and excrete bicarbonate.\n**Applied examples:** metabolic acidosis in diabetic ketoacidosis or severe diarrhoea; metabolic alkalosis after prolonged vomiting; respiratory acidosis in hypoventilation; respiratory alkalosis in acute hyperventilation. These examples illustrate disturbances and the compensatory roles of lungs and kidneys.",
 "rubric":"(A) Explains Na+/K+-ATPase-driven sodium uptake, cotransport/exchange, bicarbonate and water reabsorption, near-isosmotic reabsorption, and representative tubular secretions including H+, NH4+ and organic ions/drugs. (B) Lists principal chemical buffers and explains renal bicarbonate reclamation, H+ secretion, phosphate titration, ammonium trapping/new bicarbonate generation, plus two accurate clinical/applied acid-base examples.",
 "mcqs":[
 {"question":"The major driving force for many sodium-coupled reabsorptive processes in the proximal tubule is provided by:","options":["Apical calcium ATPase","Basolateral Na+/K+-ATPase","Luminal carbonic acid","Glomerular hydrostatic pressure alone"],"answer_index":1,"explanation":"Basolateral Na+/K+-ATPase maintains the inward sodium gradient that powers secondary active transport."},
 {"question":"During chronic metabolic acidosis, renal ammoniagenesis helps the body mainly by:","options":["Reducing all hydrogen-ion excretion","Increasing NH4+ excretion and generating new bicarbonate","Preventing filtration of bicarbonate","Increasing urinary glucose loss"],"answer_index":1,"explanation":"Glutamine metabolism produces ammonium for acid excretion and new bicarbonate returned to blood."}
 ],
 "tf":[
 {"statement":"Water reabsorption in the proximal tubule is largely coupled osmotically to solute reabsorption.","answer":true,"explanation":"The proximal tubule reabsorbs water along with sodium and other solutes, keeping tubular fluid near iso-osmotic."},
 {"statement":"The kidneys contribute to acid-base balance by reclaiming filtered bicarbonate and excreting net acid.","answer":true,"explanation":"These processes preserve and generate bicarbonate while removing nonvolatile acid."},
 {"statement":"Phosphate and ammonia are important urinary buffers for secreted hydrogen ions.","answer":true,"explanation":"They permit H+ excretion as titratable acid and ammonium."}
 ]},
 {"n":3,
 "answer":"**(A) Tubuloglomerular feedback and renal autoregulation**\nTubuloglomerular feedback is an intrarenal negative-feedback mechanism linking tubular fluid delivery to glomerular filtration rate (GFR) at an individual nephron. The macula densa cells of the distal tubule sense sodium chloride delivery. When NaCl delivery is high, macula densa signalling (including ATP/adenosine pathways) promotes afferent arteriolar constriction and suppresses renin release, tending to reduce glomerular pressure and GFR. When NaCl delivery is low, signals including nitric oxide and prostaglandins favour afferent arteriolar dilatation and stimulate renin release from juxtaglomerular cells. Renin activates the renin–angiotensin system; angiotensin II preferentially constricts the efferent arteriole at appropriate levels and supports filtration pressure. This feedback stabilises GFR and distal solute delivery, limits excessive fluid and electrolyte losses and contributes to renal autoregulation.\n\n**(B) Countercurrent multiplier system**\nThe countercurrent multiplier is generated mainly by the loop of Henle and establishes the hyperosmotic renal medullary interstitium needed to concentrate urine. The descending thin limb is highly permeable to water and relatively less permeable to solute, so water leaves as tubular fluid descends into the increasingly hyperosmotic medulla. The thick ascending limb actively reabsorbs Na+, K+ and 2Cl− through NKCC2 but is essentially impermeable to water; this adds solute to the medullary interstitium while diluting tubular fluid. Opposite flow in the two limbs and repeated small transverse gradients multiply the corticomedullary osmotic gradient along the loop. Urea recycling from the inner medullary collecting duct contributes to inner medullary hyperosmolality. The vasa recta act as countercurrent exchangers, helping preserve rather than wash out the gradient. In the presence of ADH, collecting ducts become more water-permeable and water is reabsorbed into the hyperosmotic medulla, producing concentrated urine; low ADH results in more dilute urine.",
 "rubric":"(A) Identifies macula densa sensing of distal tubular NaCl, afferent arteriolar and renin responses to high versus low delivery, and stabilisation of GFR. (B) Explains opposing loop-of-Henle limb permeability/transport, countercurrent flow and multiplication, medullary osmotic gradient, contribution of urea and vasa recta, and ADH-dependent collecting-duct water reabsorption.",
 "mcqs":[
 {"question":"Which nephron structure senses tubular NaCl delivery during tubuloglomerular feedback?","options":["Podocyte","Macula densa","Mesangial cell of the liver","Collecting-duct principal cell"],"answer_index":1,"explanation":"Macula densa cells in the distal nephron detect NaCl delivery and signal changes in arteriolar tone and renin release."},
 {"question":"The thick ascending limb contributes to the medullary osmotic gradient because it:","options":["Is highly permeable to water","Actively reabsorbs Na+, K+ and 2Cl− but is relatively impermeable to water","Secretes large quantities of albumin","Has no active transport"],"answer_index":1,"explanation":"Solute reabsorption without accompanying water makes the thick ascending limb a key diluting segment and gradient generator."}
 ],
 "tf":[
 {"statement":"High NaCl delivery to the macula densa generally promotes afferent arteriolar constriction.","answer":true,"explanation":"This response tends to reduce glomerular capillary pressure and GFR."},
 {"statement":"The thick ascending limb is highly permeable to water.","answer":false,"explanation":"It is essentially water-impermeable while actively reabsorbing NaCl."},
 {"statement":"The vasa recta help preserve the medullary osmotic gradient by countercurrent exchange.","answer":true,"explanation":"Their hairpin arrangement and slow flow limit solute washout."}
 ]},
 {"n":4,
 "answer":"**(A) Micturition reflex**\nMicturition is the process of emptying the urinary bladder. As the bladder fills, stretch receptors in its wall are activated. Afferent impulses travel mainly through pelvic nerves to the sacral spinal cord (S2–S4). Parasympathetic efferents return through pelvic nerves, causing detrusor contraction and relaxation of the bladder outlet/internal smooth muscle. The external urethral sphincter is skeletal muscle supplied by the pudendal nerve and is under voluntary control. Pontine micturition-centre pathways coordinate detrusor contraction with sphincter relaxation; higher cortical centres can facilitate or inhibit voiding. In infants, the reflex is predominantly spinal; voluntary control develops with maturation.\n\n**(B) Abnormalities of micturition**\nCommon abnormalities include urinary retention (inability to empty completely), incontinence (involuntary leakage), frequency, urgency, nocturia, dysuria and hesitancy. Retention may result from bladder-outlet obstruction (for example prostatic enlargement), drugs, detrusor underactivity or neurological lesions. Overflow incontinence can occur when an overfilled bladder leaks. Stress incontinence is leakage during raised intra-abdominal pressure, often due to pelvic-floor or urethral support weakness. Urge incontinence is leakage associated with involuntary detrusor contractions/overactive bladder. Functional incontinence occurs when mobility or cognitive limitations prevent timely toileting. Neurogenic bladder patterns depend on the site of nervous-system injury: lesions above the sacral centre may cause loss of coordinated voluntary control, while sacral/peripheral damage can produce an areflexic or poorly contractile bladder. Dysuria commonly suggests urinary tract irritation or infection but may have other causes. Assessment depends on history, examination, urinalysis, residual urine measurement and further tests as indicated.",
 "rubric":"(A) Describes bladder stretch receptors, pelvic afferents to S2–S4, parasympathetic detrusor contraction, sphincter coordination, pudendal voluntary control and pontine/cortical modulation. (B) Defines representative abnormalities and explains causes/mechanisms, including retention, stress/urge/overflow incontinence and neurogenic dysfunction.",
 "mcqs":[
 {"question":"The main parasympathetic outflow responsible for detrusor contraction during micturition arises from:","options":["T1–T4","L1–L2","S2–S4","C5–C8"],"answer_index":2,"explanation":"Pelvic parasympathetic nerves arise from sacral spinal segments S2–S4."},
 {"question":"Stress urinary incontinence is classically associated with:","options":["Leakage during coughing or sneezing","Complete absence of urine formation","Excessive ADH secretion","Increased glomerular filtration"],"answer_index":0,"explanation":"Raised intra-abdominal pressure can overcome urethral closure when pelvic-floor/urethral support is weak."}
 ],
 "tf":[
 {"statement":"Bladder stretch-receptor afferents contribute to the micturition reflex through pelvic nerves.","answer":true,"explanation":"Bladder filling activates afferents travelling to the sacral spinal cord."},
 {"statement":"The external urethral sphincter is under voluntary control through the pudendal nerve.","answer":true,"explanation":"It is skeletal muscle supplied by somatic pudendal motor fibres."},
 {"statement":"Overflow incontinence may occur when a bladder is chronically overfilled and incompletely emptied.","answer":true,"explanation":"Retention and overdistension can cause leakage when bladder pressure exceeds outlet resistance."}
 ]},
 {"n":5,
 "answer":"**(A) Body fluid compartments**\nTotal body water in a typical adult is approximately 50–60% of body weight, varying with age, sex and body composition. About two-thirds is intracellular fluid (ICF), inside cells; about one-third is extracellular fluid (ECF), outside cells. ECF is divided principally into interstitial fluid and plasma, with a small transcellular component (for example cerebrospinal, synovial and gastrointestinal fluids). The cell membrane separates ICF from ECF; capillary walls separate plasma from interstitial fluid. Sodium is the major ECF cation and potassium the major ICF cation. Osmotic forces govern water movement between compartments.\n\n**(B) Maintenance of water balance**\nWater balance is maintained when intake equals output over time. Intake comes from drinks, food and metabolic water. Loss occurs through urine, skin, lungs and faeces. The hypothalamic osmoreceptors detect changes in plasma osmolality and regulate thirst and ADH release. Increased osmolality stimulates thirst and ADH secretion; ADH acts on V2 receptors in collecting-duct principal cells to insert aquaporin-2 channels and increase water reabsorption, concentrating urine. Reduced osmolality suppresses ADH and permits excretion of dilute urine. Effective circulating volume/pressure also regulates ADH and activates baroreceptor pathways and the renin–angiotensin–aldosterone system. Aldosterone promotes renal sodium reabsorption, with water following when appropriate; natriuretic peptides oppose sodium retention. The kidneys adjust urine volume and concentration to match intake and losses.\n\n**(C) Physiology of oedema formation**\nOedema is excess fluid accumulation in the interstitial space (or in body cavities as an effusion). Fluid movement across capillaries reflects hydrostatic and oncotic pressures, capillary permeability and lymphatic drainage. Oedema can result from increased capillary hydrostatic pressure (for example venous obstruction or heart failure), reduced plasma colloid oncotic pressure (for example severe hypoalbuminaemia in nephrotic syndrome, liver disease or malnutrition), increased capillary permeability (for example inflammation or burns), lymphatic obstruction or failure, and renal sodium/water retention that expands extracellular volume. These mechanisms may coexist. Lymphatics normally return excess interstitial fluid and protein to the circulation; when filtration exceeds lymphatic return, interstitial fluid accumulates. Clinical features depend on cause and site and may include dependent pitting swelling or pulmonary oedema.",
 "rubric":"(A) Defines ICF and ECF, gives approximate proportions and ECF subdivisions, and identifies major ionic differences/barriers. (B) Explains intake/output, hypothalamic osmoreceptors, thirst, ADH–V2–aquaporin mechanism, renal concentration/dilution and volume-related hormonal control. (C) Defines oedema and explains increased hydrostatic pressure, reduced plasma oncotic pressure, increased permeability, lymphatic obstruction and renal sodium/water retention with examples.",
 "mcqs":[
 {"question":"The largest body-fluid compartment in a typical adult is the:","options":["Plasma","Interstitial fluid","Intracellular fluid","Transcellular fluid"],"answer_index":2,"explanation":"Approximately two-thirds of total body water is intracellular."},
 {"question":"ADH increases collecting-duct water permeability mainly by promoting insertion of:","options":["Aquaporin-2 channels","Sodium-glucose cotransporters","ENaC channels only","NKCC2 transporters"],"answer_index":0,"explanation":"ADH acts on V2 receptors to promote aquaporin-2 insertion in the apical membrane of principal cells."}
 ],
 "tf":[
 {"statement":"Sodium is the major cation of extracellular fluid, while potassium is the major intracellular cation.","answer":true,"explanation":"These ionic distributions are maintained largely by selective permeability and Na+/K+-ATPase."},
 {"statement":"Increased plasma osmolality normally suppresses thirst and ADH secretion.","answer":false,"explanation":"Increased osmolality stimulates both thirst and ADH release."},
 {"statement":"Reduced plasma albumin can contribute to oedema by lowering plasma colloid oncotic pressure.","answer":true,"explanation":"Lower oncotic pressure reduces the force retaining fluid within capillaries."}
 ]}
 ]$payload$::jsonb) as p(n integer,answer text,rubric text,mcqs jsonb,tf jsonb)
),
targets as (
 select i.id,i.sort_order,p.answer,p.rubric,p.mcqs,p.tf
 from payload p
 join public.library_collections c on c.source_reference='FUHSO-PHYS-INC-2025-05-12-PHS206-RENAL'
 join public.library_items i on i.collection_id=c.id and i.sort_order=p.n
),
answers as (
 insert into public.library_answers(item_id,answer_kind,body,source_attribution,author_label,status)
 select id,'proposed_model',answer,
 'AI-authored educational draft based on the supplied PHS206 source questions and standard physiology; not supplied by FUHSO and not an official answer key.',
 'AI-authored provisional model answer · faculty review required','draft'
 from targets t
 where not exists(select 1 from public.library_answers a where a.item_id=t.id and a.answer_kind='proposed_model')
 returning id
),
rubrics as (
 insert into public.library_rubric_criteria(item_id,sort_order,criterion,descriptor,marks,status)
 select id,1,'Assessment guide',rubric,null,'draft'
 from targets t
 where not exists(select 1 from public.library_rubric_criteria r where r.item_id=t.id)
 returning id
),
mcqs as (
 insert into public.library_derivatives(source_item_id,derivative_format,content,generation_method,provenance_notes,review_status)
 select t.id,'mcq',m.value,'AI-authored derivative from source item',
 'Provisional practice question; not copied from the source paper. Faculty review required before approval or release.','draft'
 from targets t cross join lateral jsonb_array_elements(t.mcqs) as m(value)
 where not exists(select 1 from public.library_derivatives d where d.source_item_id=t.id
  and d.derivative_format='mcq' and d.content->>'question'=m.value->>'question')
 returning id
),
tfs as (
 insert into public.library_derivatives(source_item_id,derivative_format,content,generation_method,provenance_notes,review_status)
 select t.id,'true_false',jsonb_build_object('question','Question '||t.sort_order||' · practice set 1','statements',t.tf),
 'AI-authored derivative from source item',
 'Three provisional true/false statements; not copied from the source paper. Faculty review required before approval or release.','draft'
 from targets t
 where not exists(select 1 from public.library_derivatives d where d.source_item_id=t.id
  and d.derivative_format='true_false'
  and d.content->>'question'='Question '||t.sort_order||' · practice set 1')
 returning id
)
select (select count(*) from answers) as proposed_answers_inserted,
       (select count(*) from rubrics) as rubrics_inserted,
       (select count(*) from mcqs) as mcq_derivatives_inserted,
       (select count(*) from tfs) as tf_sets_inserted;

do $$
declare a integer; r integer; m integer; t integer;
begin
 select count(*) into a from public.library_answers x join public.library_items i on i.id=x.item_id
 join public.library_collections c on c.id=i.collection_id
 where c.source_reference='FUHSO-PHYS-INC-2025-05-12-PHS206-RENAL' and x.answer_kind='proposed_model' and x.status='draft';
 select count(*) into r from public.library_rubric_criteria x join public.library_items i on i.id=x.item_id
 join public.library_collections c on c.id=i.collection_id
 where c.source_reference='FUHSO-PHYS-INC-2025-05-12-PHS206-RENAL' and x.status='draft';
 select count(*) into m from public.library_derivatives x join public.library_items i on i.id=x.source_item_id
 join public.library_collections c on c.id=i.collection_id
 where c.source_reference='FUHSO-PHYS-INC-2025-05-12-PHS206-RENAL' and x.derivative_format='mcq' and x.review_status='draft';
 select count(*) into t from public.library_derivatives x join public.library_items i on i.id=x.source_item_id
 join public.library_collections c on c.id=i.collection_id
 where c.source_reference='FUHSO-PHYS-INC-2025-05-12-PHS206-RENAL' and x.derivative_format='true_false' and x.review_status='draft';
 if a<>5 or r<>5 or m<>10 or t<>5 then
  raise exception 'PHS206 enrichment check failed: answers %, rubrics %, MCQs %, T/F sets %; expected 5,5,10,5.',a,r,m,t;
 end if;
end $$;

commit;

select i.sort_order,i.source_item_label,
 count(distinct a.id) filter(where a.answer_kind='proposed_model' and a.status='draft') as proposed_answers,
 count(distinct rc.id) filter(where rc.status='draft') as rubric_criteria,
 count(distinct d.id) filter(where d.derivative_format='mcq' and d.review_status='draft') as mcqs,
 count(distinct d.id) filter(where d.derivative_format='true_false' and d.review_status='draft') as tf_sets
from public.library_collections c join public.library_items i on i.collection_id=c.id
left join public.library_answers a on a.item_id=i.id
left join public.library_rubric_criteria rc on rc.item_id=i.id
left join public.library_derivatives d on d.source_item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2025-05-12-PHS206-RENAL'
group by i.id,i.sort_order,i.source_item_label order by i.sort_order;
