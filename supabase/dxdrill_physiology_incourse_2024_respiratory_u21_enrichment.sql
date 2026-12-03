-- FUHSO U21 Respiratory Physiology (PHY 204) CA · 17 September 2024
-- Provisional AI-authored answers, rubrics, MCQs and T/F practice sets.
-- Source transcription correction: Question 5 reads "clinical control", not "chemical control".
-- Each T/F set contains FOUR statements, matching the established DxDrill format.
begin;

do $$
declare c integer; q integer;
begin
 select count(*) into c from public.library_collections
 where source_reference='FUHSO-PHYS-INC-2024-09-17-U21-PHS204-RESP' and collection_type='incourse' and status='draft';
 select count(*) into q from public.library_items i join public.library_collections lc on lc.id=i.collection_id
 where lc.source_reference='FUHSO-PHYS-INC-2024-09-17-U21-PHS204-RESP';
 if c<>1 or q<>5 then raise exception 'Expected one draft collection with five source questions; found collections %, questions %.',c,q; end if;
end $$;

-- Correct the one transcription discrepancy against the original paper.
update public.library_items i
set prompt='Write an essay on the clinical control of respiration with the applied physiology.'
from public.library_collections c
where c.id=i.collection_id
 and c.source_reference='FUHSO-PHYS-INC-2024-09-17-U21-PHS204-RESP'
 and i.sort_order=5;

with payload as (
 select * from jsonb_to_recordset($data$
[
{"n":1,"answer":"The pleura is a double-layered serous membrane associated with each lung. The visceral pleura closely covers the lung surface and enters the fissures; the parietal pleura lines the thoracic wall, diaphragm and mediastinum. The potential space between the layers is the pleural cavity, which normally contains a thin film of pleural fluid. The fluid lubricates the surfaces and allows the lungs to move with minimal friction during breathing. Cohesion between the layers helps couple lung movement to expansion of the thoracic cage. Intrapleural pressure is normally subatmospheric because the lungs recoil inward while the chest wall tends to recoil outward; this pressure relationship helps keep the lungs expanded. Clinical correlates include pneumothorax (air in the pleural cavity, disrupting the normal pressure relationship and potentially collapsing the lung), pleural effusion (excess fluid that can compress the lung), haemothorax (blood in the pleural cavity), pleurisy (inflamed pleural surfaces causing pain, often worse on inspiration) and pleural thickening/adhesions, which may restrict lung expansion. Annotated diagram should show lung, visceral pleura, parietal pleura, pleural cavity/fluid, chest wall and diaphragm.","rubric":"Defines and distinguishes visceral and parietal pleura; describes the pleural cavity and fluid; explains lubrication, coupling and subatmospheric intrapleural pressure; gives relevant clinical correlates and their effects; diagram correctly labels the pleural layers, cavity, lung and thoracic wall.","mcqs":[{"question":"Which pleural layer is directly adherent to the surface of the lung?","options":["Parietal pleura","Visceral pleura","Endothoracic fascia","Pericardium"],"answer_index":1,"explanation":"The visceral pleura closely invests the lung surface and extends into its fissures."},{"question":"Air entering the pleural cavity is termed:","options":["Pleural effusion","Haemothorax","Pneumothorax","Pleurisy"],"answer_index":2,"explanation":"Pneumothorax is the presence of air in the pleural space."}],"tf":[{"statement":"The visceral pleura directly covers the lungs.","answer":true,"explanation":"It is the pleural layer adherent to the lung surface."},{"statement":"The parietal pleura lines parts of the thoracic cavity.","answer":true,"explanation":"It lines the thoracic wall, diaphragm and mediastinum."},{"statement":"The normal pleural cavity contains a large volume of air.","answer":false,"explanation":"It is a potential space containing a thin film of pleural fluid."},{"statement":"Pneumothorax may cause the affected lung to collapse.","answer":true,"explanation":"Pleural air disrupts the normal pressure relationship that keeps the lung expanded."}]},
{"n":2,"answer":"Pulmonary dead space is the portion of inspired ventilation that does not participate effectively in gas exchange. Anatomical dead space is air in the conducting passages (from the nose/mouth through the terminal bronchioles), where gas exchange does not normally occur. Alveolar dead space is ventilation reaching alveoli that are not adequately perfused by pulmonary capillary blood. Physiological dead space is the sum of anatomical and alveolar dead space. In healthy lungs, alveolar dead space is small and physiological dead space is close to anatomical dead space. Alveolar dead space increases when ventilation is present but perfusion is reduced, for example in pulmonary embolism, severe hypotension/low cardiac output and some forms of emphysema. Increased dead space makes ventilation less efficient because more of each breath fails to exchange gases; greater minute ventilation may be required to maintain arterial carbon dioxide. Dead-space assessment can therefore help evaluate ventilatory efficiency and pulmonary vascular or ventilation–perfusion abnormalities.","rubric":"Defines dead space; distinguishes anatomical, alveolar and physiological dead space; explains the ventilation/perfusion basis of alveolar dead space; gives appropriate clinical examples; states the clinical effect on ventilatory efficiency and gas exchange.","mcqs":[{"question":"Physiological dead space consists of:","options":["Anatomical dead space only","Alveolar dead space only","Anatomical plus alveolar dead space","Residual volume plus tidal volume"],"answer_index":2,"explanation":"Physiological dead space is the combined anatomical and alveolar dead-space volume."},{"question":"Which condition can increase alveolar dead space by reducing pulmonary perfusion?","options":["Pulmonary embolism","Acute bronchitis alone","Increased surfactant secretion","Simple upper-airway obstruction"],"answer_index":0,"explanation":"A pulmonary embolus obstructs perfusion to ventilated alveoli."}],"tf":[{"statement":"Anatomical dead space includes the conducting airways.","answer":true,"explanation":"Gas exchange does not normally occur in the conducting zone."},{"statement":"Alveolar dead space refers to perfused alveoli that receive no ventilation.","answer":false,"explanation":"That describes shunt-like units; alveolar dead space is ventilated but poorly or unperfused alveoli."},{"statement":"Physiological dead space is the sum of anatomical and alveolar dead space.","answer":true,"explanation":"It includes both conducting-airway and alveolar components."},{"statement":"Pulmonary embolism may increase alveolar dead space.","answer":true,"explanation":"It reduces perfusion to alveoli that may remain ventilated."}]},
{"n":3,"answer":"The oxy-haemoglobin dissociation curve shows the relationship between the partial pressure of oxygen (PO2) and the percentage saturation of haemoglobin with oxygen. It is sigmoid because oxygen binding to haemoglobin is cooperative: binding of one oxygen molecule increases the affinity for subsequent oxygen molecules. The upper plateau means haemoglobin remains highly saturated over a range of relatively high PO2 values, supporting oxygen loading in the lungs. The steep portion at lower PO2 allows substantial oxygen unloading in tissues with a modest fall in PO2. A right shift (increased P50 and reduced haemoglobin affinity) occurs with increased carbon dioxide, increased hydrogen ion concentration/reduced pH, increased temperature and increased 2,3-BPG; it promotes oxygen unloading. A left shift (reduced P50 and increased affinity) occurs with the opposite changes, fetal haemoglobin and carbon monoxide binding; it favours oxygen binding but may impair tissue unloading. The Bohr effect describes the influence of increased CO2 and H+ in tissues in reducing haemoglobin affinity for oxygen.","rubric":"Defines the axes and significance of the curve; explains its sigmoid shape/cooperative binding; describes plateau and steep portions; correctly identifies right- and left-shifting factors and their effects on affinity/unloading; explains the Bohr effect.","mcqs":[{"question":"The sigmoid shape of the oxy-haemoglobin dissociation curve is mainly due to:","options":["Cooperative binding of oxygen to haemoglobin","Dissolution of oxygen in plasma","The Bohr effect alone","Pulmonary surfactant"],"answer_index":0,"explanation":"Binding of one oxygen molecule increases haemoglobin's affinity for additional oxygen molecules."},{"question":"Which change shifts the oxy-haemoglobin dissociation curve to the right?","options":["Reduced temperature","Reduced 2,3-BPG","Increased hydrogen ion concentration","Reduced carbon dioxide"],"answer_index":2,"explanation":"Increased H+ (lower pH) reduces haemoglobin affinity and shifts the curve right."}],"tf":[{"statement":"The oxy-haemoglobin dissociation curve is sigmoid in shape.","answer":true,"explanation":"Its S-shape reflects cooperative oxygen binding."},{"statement":"A right shift indicates increased haemoglobin affinity for oxygen.","answer":false,"explanation":"A right shift indicates reduced affinity and facilitates oxygen unloading."},{"statement":"Increased temperature can shift the curve to the right.","answer":true,"explanation":"Higher temperature promotes oxygen release from haemoglobin."},{"statement":"The plateau portion helps preserve high haemoglobin saturation at relatively high PO2.","answer":true,"explanation":"Saturation changes relatively little across the upper plateau."}]},
{"n":4,"answer":"Pulmonary surfactant is a surface-active material lining the alveoli, produced mainly by type II alveolar pneumocytes. It consists principally of phospholipids (especially dipalmitoylphosphatidylcholine) with specific surfactant proteins. By reducing surface tension at the air–liquid interface, surfactant increases lung compliance, reduces the work required to inflate the lungs, helps stabilise alveoli of different sizes and limits their tendency to collapse at end-expiration. It also contributes to innate pulmonary defence. Surfactant deficiency is important in neonatal respiratory distress syndrome, especially in premature infants whose type II pneumocytes are immature. Deficiency increases alveolar surface tension, promotes widespread atelectasis, reduces compliance and causes ventilation–perfusion mismatch and hypoxaemia; affected infants may show respiratory distress, grunting, nasal flaring and chest retractions. Surfactant dysfunction or inactivation can also occur in acute respiratory distress syndrome. Management of neonatal deficiency includes respiratory support (such as CPAP/oxygen as clinically indicated) and exogenous surfactant; antenatal corticosteroids in pregnancies at risk of preterm delivery accelerate fetal lung maturation.","rubric":"Identifies source and composition of surfactant; explains reduction of surface tension and effects on compliance, work of breathing and alveolar stability; describes deficiency and its pathophysiological consequences; discusses neonatal respiratory distress syndrome and appropriate clinical management; may mention surfactant dysfunction in ARDS.","mcqs":[{"question":"Pulmonary surfactant is produced mainly by:","options":["Type I pneumocytes","Type II pneumocytes","Alveolar macrophages","Pulmonary endothelial cells"],"answer_index":1,"explanation":"Type II alveolar cells synthesise and secrete pulmonary surfactant."},{"question":"A major mechanical effect of pulmonary surfactant is to:","options":["Increase alveolar surface tension","Reduce lung compliance","Reduce alveolar surface tension and help prevent collapse","Prevent pulmonary blood flow"],"answer_index":2,"explanation":"Surfactant lowers surface tension, increases compliance and stabilises alveoli."}],"tf":[{"statement":"Type II pneumocytes are the principal source of pulmonary surfactant.","answer":true,"explanation":"They synthesise and secrete surfactant."},{"statement":"Surfactant increases alveolar surface tension.","answer":false,"explanation":"It reduces surface tension at the alveolar air–liquid interface."},{"statement":"Surfactant deficiency can contribute to neonatal respiratory distress syndrome.","answer":true,"explanation":"Premature infants may have insufficient surfactant because type II cells are immature."},{"statement":"Surfactant deficiency tends to reduce lung compliance.","answer":true,"explanation":"Increased surface tension makes the lungs harder to inflate."}]},
{"n":5,"answer":"Respiratory control is coordinated by neural centres in the brainstem and modified by chemical feedback from carbon dioxide, hydrogen ions and oxygen. Central chemoreceptors, located in the medullary region and responding chiefly to changes in cerebrospinal-fluid H+ generated from arterial CO2, provide a major drive to ventilation. Peripheral chemoreceptors in the carotid and aortic bodies respond to reduced arterial PO2 (particularly when it falls substantially), increased arterial CO2 and increased H+. A rise in arterial CO2 increases ventilation; CO2 crosses the blood–brain barrier and alters CSF H+, stimulating central chemoreceptors. Peripheral chemoreceptors provide rapid responses, especially to hypoxaemia and also to hypercapnia/acidaemia. Brainstem respiratory networks generate the basic rhythm and adjust the rate and depth of breathing; pontine influences help shape the pattern. Pulmonary stretch and irritant receptors, proprioceptors and higher brain centres also modify breathing. Applied physiology includes the ventilatory response to high altitude (hypoxaemia stimulates peripheral chemoreceptors), respiratory compensation for metabolic acidosis (increased ventilation lowers CO2), reduced ventilatory drive with some sedative/opioid drugs, and altered breathing in chronic lung disease or brainstem injury. The question on the source paper says “clinical control”; this answer addresses the clinical/physiological control of respiration, including its chemical feedback mechanisms.","rubric":"Describes brainstem respiratory control; distinguishes central and peripheral chemoreceptors and their stimuli; explains CO2/H+ and hypoxic ventilatory responses; includes relevant neural/reflex modulation; relates the control mechanisms to appropriate applied/clinical examples. Retain the source wording “clinical control”.","mcqs":[{"question":"Central chemoreceptors increase ventilation chiefly in response to:","options":["A fall in CSF hydrogen ion concentration","A rise in CSF hydrogen ion concentration associated with increased CO2","A rise in blood glucose","A fall in plasma sodium"],"answer_index":1,"explanation":"CO2 crosses the blood–brain barrier and generates H+ in CSF, stimulating central chemoreceptors."},{"question":"The peripheral chemoreceptors most sensitive to a substantial fall in arterial PO2 are located in the:","options":["Carotid and aortic bodies","Pulmonary alveoli","Medullary respiratory centre only","Pleural membranes"],"answer_index":0,"explanation":"The carotid and aortic bodies detect hypoxaemia as well as changes in CO2 and H+."}],"tf":[{"statement":"Central chemoreceptors respond chiefly to changes in CO2 through changes in CSF hydrogen ion concentration.","answer":true,"explanation":"CO2 diffuses into CSF and generates H+, which stimulates central chemoreceptors."},{"statement":"Carotid bodies are peripheral chemoreceptors.","answer":true,"explanation":"The carotid bodies detect arterial blood-gas and pH changes."},{"statement":"A substantial fall in arterial PO2 can stimulate peripheral chemoreceptors and increase ventilation.","answer":true,"explanation":"Hypoxaemia activates carotid and aortic body afferents."},{"statement":"Opioid drugs can increase respiratory drive and cause hyperventilation.","answer":false,"explanation":"Opioids can depress brainstem respiratory centres and reduce ventilatory drive."}]}
]
$data$::jsonb) as p(n integer,answer text,rubric text,mcqs jsonb,tf jsonb)
),
targets as (
 select i.id,i.sort_order,p.answer,p.rubric,p.mcqs,p.tf
 from public.library_items i
 join public.library_collections c on c.id=i.collection_id
 join payload p on p.n=i.sort_order
 where c.source_reference='FUHSO-PHYS-INC-2024-09-17-U21-PHS204-RESP'
),
answers as (
 insert into public.library_answers(item_id,answer_kind,body,source_attribution,author_label,status)
 select t.id,'proposed_model',t.answer,
 'AI-authored educational draft based on the supplied FUHSO Respiratory Physiology CA source; not an official FUHSO answer key.',
 'AI-authored provisional model answer · faculty review required','draft'
 from targets t
 where not exists(select 1 from public.library_answers a where a.item_id=t.id and a.answer_kind='proposed_model')
 returning id
),
rubrics as (
 insert into public.library_rubric_criteria(item_id,sort_order,criterion,descriptor,marks,status)
 select t.id,1,'Assessment guide',t.rubric,null,'draft'
 from targets t
 where not exists(select 1 from public.library_rubric_criteria r where r.item_id=t.id)
 returning id
),
mcqs as (
 insert into public.library_derivatives(source_item_id,derivative_format,content,generation_method,provenance_notes,review_status)
 select t.id,'mcq',m.value,'AI-authored derivative from source item',
 'Provisional practice question; not copied from the source paper. Faculty review required before approval or release.','draft'
 from targets t cross join lateral jsonb_array_elements(t.mcqs) m(value)
 where not exists(select 1 from public.library_derivatives d where d.source_item_id=t.id and d.derivative_format='mcq' and d.content->>'question'=m.value->>'question')
 returning id
),
tfs as (
 insert into public.library_derivatives(source_item_id,derivative_format,content,generation_method,provenance_notes,review_status)
 select t.id,'true_false',
 jsonb_build_object('question','Question '||t.sort_order||' · practice set 1','statements',t.tf),
 'AI-authored derivative from source item',
 'Four provisional true/false statements; not copied from the source paper. Faculty review required before approval or release.','draft'
 from targets t
 where jsonb_array_length(t.tf)=4
 and not exists(select 1 from public.library_derivatives d where d.source_item_id=t.id and d.derivative_format='true_false' and d.content->>'question'='Question '||t.sort_order||' · practice set 1')
 returning id
)
select (select count(*) from answers) as proposed_answers_inserted,
 (select count(*) from rubrics) as rubrics_inserted,
 (select count(*) from mcqs) as mcq_derivatives_inserted,
 (select count(*) from tfs) as tf_sets_inserted;

do $$
declare a integer; r integer; m integer; t integer; bad integer;
begin
 select count(*) into a from public.library_answers x join public.library_items i on i.id=x.item_id join public.library_collections c on c.id=i.collection_id
 where c.source_reference='FUHSO-PHYS-INC-2024-09-17-U21-PHS204-RESP' and x.answer_kind='proposed_model' and x.status='draft';
 select count(*) into r from public.library_rubric_criteria x join public.library_items i on i.id=x.item_id join public.library_collections c on c.id=i.collection_id
 where c.source_reference='FUHSO-PHYS-INC-2024-09-17-U21-PHS204-RESP' and x.status='draft';
 select count(*) into m from public.library_derivatives x join public.library_items i on i.id=x.source_item_id join public.library_collections c on c.id=i.collection_id
 where c.source_reference='FUHSO-PHYS-INC-2024-09-17-U21-PHS204-RESP' and x.derivative_format='mcq' and x.review_status='draft';
 select count(*) into t from public.library_derivatives x join public.library_items i on i.id=x.source_item_id join public.library_collections c on c.id=i.collection_id
 where c.source_reference='FUHSO-PHYS-INC-2024-09-17-U21-PHS204-RESP' and x.derivative_format='true_false' and x.review_status='draft';
 select count(*) into bad from public.library_derivatives d join public.library_items i on i.id=d.source_item_id join public.library_collections c on c.id=i.collection_id
 where c.source_reference='FUHSO-PHYS-INC-2024-09-17-U21-PHS204-RESP' and d.derivative_format='true_false'
 and jsonb_array_length(d.content->'statements')<>4;
 if a<>5 or r<>5 or m<>10 or t<>5 or bad<>0 then
  raise exception 'Enrichment check failed: answers %, rubrics %, MCQs %, T/F sets %, non-four-statement sets %; expected 5,5,10,5,0.',a,r,m,t,bad;
 end if;
end $$;
commit;

select i.sort_order,i.source_item_label,i.prompt,
 count(distinct a.id) filter(where a.answer_kind='proposed_model') as proposed_answers,
 count(distinct rc.id) as rubric_criteria,
 count(distinct d.id) filter(where d.derivative_format='mcq') as mcqs,
 count(distinct d.id) filter(where d.derivative_format='true_false') as tf_sets,
 max(jsonb_array_length(d.content->'statements')) filter(where d.derivative_format='true_false') as statements_per_tf_set
from public.library_collections c
join public.library_items i on i.collection_id=c.id
left join public.library_answers a on a.item_id=i.id
left join public.library_rubric_criteria rc on rc.item_id=i.id
left join public.library_derivatives d on d.source_item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-09-17-U21-PHS204-RESP'
group by i.id,i.sort_order,i.source_item_label,i.prompt order by i.sort_order;
