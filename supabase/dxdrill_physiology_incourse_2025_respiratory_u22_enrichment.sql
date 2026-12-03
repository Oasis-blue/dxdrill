-- FUHSO U22 PHS 204 Respiratory Physiology · 30 July 2025 enrichment
-- AI-authored proposed answers, qualitative rubrics, MCQ and T/F derivatives.
-- These are provisional educational drafts, not an official answer key.
-- Source paper shows no per-question marks; no mark allocations are invented.
begin;

do $$
begin
  if not exists (
    select 1 from public.library_collections
    where source_reference='FUHSO-PHYS-INC-2025-07-30-U22-PHS204-RESP'
      and collection_type='incourse' and status='draft'
  ) then
    raise exception 'Respiratory source collection missing or not draft; enrichment aborted.';
  end if;
  if (select count(*) from public.library_items i
      join public.library_collections c on c.id=i.collection_id
      where c.source_reference='FUHSO-PHYS-INC-2025-07-30-U22-PHS204-RESP') <> 4 then
    raise exception 'Respiratory source collection must contain exactly four questions.';
  end if;
end $$;

with payload as (
  select * from jsonb_to_recordset($payload$
  [
    {
      "n":1,
      "answer":"**Respiratory airway and its subdivisions**\nThe respiratory airway is the passage through which air moves between the atmosphere and the gas-exchanging parts of the lungs. It is divided functionally into a conducting zone and a respiratory zone.\n\n**Conducting zone:** nose and nasal cavity → pharynx → larynx → trachea → main bronchi → lobar bronchi → segmental bronchi → smaller bronchi → bronchioles → terminal bronchioles. It conducts, warms, humidifies and filters inspired air. Cartilage supports the trachea and bronchi; the bronchioles lack cartilage and contain smooth muscle. Mucus and cilia move trapped particles towards the pharynx (mucociliary escalator). The conducting zone does not normally take part in gas exchange and forms the anatomical dead space (about 150 mL in a typical adult, varying with body size).\n\n**Respiratory zone:** respiratory bronchioles → alveolar ducts → alveolar sacs → alveoli. Alveoli are thin-walled structures closely surrounded by pulmonary capillaries. Type I pneumocytes form most of the thin gas-exchange surface; type II pneumocytes secrete surfactant and can replace damaged alveolar cells. Alveolar macrophages provide defence. Oxygen diffuses from alveolar gas into blood and carbon dioxide diffuses from blood into alveoli across the respiratory membrane.\n\n**Diagram guide (labels to include):** nasal cavity; pharynx; larynx; trachea; right and left main bronchi; lobar/segmental bronchi; bronchioles; terminal bronchiole (end of conducting zone); respiratory bronchiole; alveolar duct; alveolar sac/alveoli (respiratory zone). Show the conducting-to-respiratory zone boundary.\n\n**Dead spaces and clinical importance**\nAnatomical dead space is the volume of conducting airways where gas exchange does not occur. Alveolar dead space is the volume of ventilated alveoli that receive little or no blood flow. Physiological dead space is the sum of anatomical and alveolar dead space. In healthy lungs, physiological dead space is close to anatomical dead space; it increases when alveolar perfusion is impaired. Examples include pulmonary embolism, low cardiac output and emphysematous destruction of the pulmonary capillary bed. Increased dead space makes ventilation less efficient because a greater fraction of each breath does not participate in gas exchange; it can increase the ventilatory requirement and contribute to abnormal arterial CO2. Dead-space measurement and the Bohr equation can help assess ventilatory efficiency. The term “pathological dead space” is commonly used for the additional alveolar dead space created by disease.",
      "rubric":"Identifies and correctly orders the conducting and respiratory zones from nose to alveoli; distinguishes terminal bronchioles from respiratory bronchioles; describes airway functions and key alveolar cell roles; explains anatomical, alveolar and physiological dead space; gives relevant pathological examples and explains impaired gas-exchange/ventilatory efficiency. A diagram should be clearly labelled. No numerical marks are assigned because none appear on the source paper.",
      "mcqs":[
        {"question":"Which structure marks the end of the conducting zone of the respiratory system?","options":["Respiratory bronchiole","Terminal bronchiole","Alveolar duct","Alveolar sac"],"answer_index":1,"explanation":"Terminal bronchioles are the final airways of the conducting zone; respiratory bronchioles begin the respiratory zone."},
        {"question":"Physiological dead space is defined as:","options":["Anatomical dead space alone","Alveolar dead space alone","The sum of anatomical and alveolar dead spaces","The volume of residual air after maximal expiration"],"answer_index":2,"explanation":"Physiological dead space includes conducting-airway dead space and ventilated but unperfused/underperfused alveoli."}
      ],
      "tf":[
        {"statement":"The terminal bronchiole is the final part of the conducting zone.","answer":true,"explanation":"The respiratory zone begins at the respiratory bronchioles."},
        {"statement":"Type II alveolar cells produce pulmonary surfactant.","answer":true,"explanation":"Type II pneumocytes synthesise and secrete surfactant."},
        {"statement":"Alveolar dead space refers to alveoli that are perfused but not ventilated.","answer":false,"explanation":"Alveolar dead space consists of ventilated alveoli with absent or markedly reduced perfusion."}
      ]
    },
    {
      "n":2,
      "answer":"**Respiratory compliance**\nCompliance is the distensibility of the lungs or respiratory system, expressed as the change in volume per unit change in transpulmonary pressure: C = ΔV/ΔP. High compliance means that a relatively small pressure change produces a large volume change; low compliance means the lungs are stiff and require greater pressure to expand. Lung compliance is influenced by elastic tissue and alveolar surface tension. Surfactant reduces surface tension and increases compliance. Compliance is reduced in pulmonary fibrosis, pulmonary oedema and surfactant deficiency, and increased in emphysema due to loss of elastic recoil (although expiratory emptying is impaired). The lung and chest wall have separate pressure-volume properties; total respiratory-system compliance is lower than either component alone.\n\n**Physiology of the pleural membrane**\nThe pleura is a serous membrane with two layers: visceral pleura closely covering the lungs and parietal pleura lining the thoracic wall, diaphragm and mediastinum. A thin film of pleural fluid lies between them in the potential pleural cavity. The fluid lubricates the surfaces and permits low-friction movement during breathing. Surface forces within the fluid help keep the two pleural layers apposed, coupling the lungs to movements of the thoracic wall. The elastic recoil of the lungs tends to pull them inward while the chest wall tends to spring outward; these opposing tendencies create a normally subatmospheric intrapleural pressure. The resulting transpulmonary pressure (alveolar pressure minus intrapleural pressure) keeps the lungs expanded. During inspiration, thoracic expansion makes intrapleural pressure more negative and increases transpulmonary pressure, expanding the lungs.\n\n**Contribution to compliance and functional failure**\nThe pleural fluid and intact pleural surfaces allow the lungs to follow chest-wall expansion while sliding smoothly. Loss of the normal negative intrapleural pressure or separation of the pleural layers disrupts this mechanical coupling and can cause partial or complete lung collapse. In pneumothorax, air enters the pleural space and intrapleural pressure approaches atmospheric pressure, reducing transpulmonary pressure; the affected lung recoils and collapses. Pleural effusion is accumulation of excess fluid, which can compress the lung and restrict expansion. Pleural thickening/fibrosis can also restrict movement and reduce compliance. These conditions cause increased work of breathing and, when severe, impaired ventilation and gas exchange.",
      "rubric":"Defines compliance as change in volume per change in distending pressure and explains high/low compliance with relevant examples; describes visceral and parietal pleura, pleural fluid, lubrication, subatmospheric intrapleural pressure and transpulmonary pressure; explains coupling of lung and chest wall; relates pneumothorax, effusion or pleural fibrosis to impaired expansion, reduced compliance and increased work of breathing.",
      "mcqs":[
        {"question":"Lung compliance is best expressed as:","options":["Change in pressure divided by change in volume","Change in volume divided by change in transpulmonary pressure","Airflow divided by airway resistance","Residual volume divided by tidal volume"],"answer_index":1,"explanation":"Compliance is the change in lung volume per unit change in transpulmonary pressure."},
        {"question":"The immediate mechanical consequence of air entering the pleural cavity in a pneumothorax is usually:","options":["An increase in transpulmonary pressure","Loss of the normal negative intrapleural pressure and lung recoil","Increased surfactant secretion","Increased pulmonary capillary perfusion"],"answer_index":1,"explanation":"Pleural air abolishes the normal subatmospheric pressure coupling, allowing the lung to recoil."}
      ],
      "tf":[
        {"statement":"Pulmonary surfactant increases lung compliance by reducing alveolar surface tension.","answer":true,"explanation":"Reduced surface tension makes alveoli easier to expand."},
        {"statement":"The pleural cavity normally contains a large volume of air.","answer":false,"explanation":"It is a potential space containing a thin film of lubricating pleural fluid."},
        {"statement":"Pneumothorax can reduce transpulmonary pressure and cause lung collapse.","answer":true,"explanation":"Air in the pleural space disrupts the pressure gradient that normally keeps the lung expanded."}
      ]
    },
    {
      "n":3,
      "answer":"**(A) Transport of oxygen in blood**\nOxygen is transported in two forms: (1) combined reversibly with haemoglobin in red blood cells as oxyhaemoglobin (about 98–99% under usual conditions), and (2) physically dissolved in plasma (about 1–2%). Each gram of haemoglobin can bind approximately 1.34 mL of oxygen. The dissolved fraction is small but determines the partial pressure of oxygen (PO2). Oxygen loading occurs in pulmonary capillaries where alveolar PO2 is high; unloading occurs in tissues where PO2 is lower.\n\n**(B) Physiological significance of the oxygen–haemoglobin dissociation curve**\nThe curve relates PO2 to percentage haemoglobin saturation. Its sigmoid shape is due to cooperative binding: binding of one oxygen molecule increases haemoglobin affinity for the next. The plateau at high PO2 helps maintain near-maximal haemoglobin saturation despite moderate falls in alveolar PO2. The steep portion at lower PO2 allows substantial oxygen unloading with a small fall in tissue PO2. A right shift (increased P50, reduced affinity) occurs with increased CO2, increased H+, increased temperature and increased 2,3-BPG; it facilitates tissue unloading (Bohr effect is the CO2/H+ component). A left shift (reduced P50, increased affinity) occurs with the reverse changes, fetal haemoglobin and carbon monoxide binding; it favours loading but can impede tissue unloading.\n\n**(C) Haldane effect compared with Bohr effect**\nThe Bohr effect describes the effect of CO2 and H+ on oxygen binding: increased tissue CO2/H+ reduces haemoglobin's affinity for oxygen and shifts the oxygen dissociation curve to the right, promoting oxygen release in tissues. In the lungs, CO2 removal and lower H+ favour oxygen loading.\n\nThe Haldane effect describes the effect of oxygenation of haemoglobin on CO2 transport: deoxygenated haemoglobin can carry more CO2 (as carbaminohaemoglobin) and buffer more H+, thereby facilitating CO2 carriage in tissues. Oxygenation of haemoglobin in the lungs reduces its capacity to carry CO2 and H+, promoting CO2 unloading into alveoli. Thus, Bohr concerns the influence of CO2/H+ on oxygen carriage; Haldane concerns the influence of oxygenation on CO2 carriage.",
      "rubric":"States the two forms of oxygen transport and their relative proportions; explains haemoglobin binding and dissolved oxygen/PO2; describes the sigmoid curve, plateau and steep portions, cooperative binding and shifts; accurately distinguishes Bohr (CO2/H+ effect on O2 affinity) from Haldane (oxygenation state of Hb affects CO2/H+ carriage).",
      "mcqs":[
        {"question":"Most oxygen in arterial blood is transported:","options":["Dissolved freely in plasma","Bound reversibly to haemoglobin","As bicarbonate ions","Bound to albumin"],"answer_index":1,"explanation":"The great majority of oxygen is carried bound to haemoglobin as oxyhaemoglobin."},
        {"question":"The Bohr effect refers to the reduction in haemoglobin affinity for oxygen caused by increased:","options":["Carbon dioxide and hydrogen ion concentration","Plasma glucose","Plasma calcium","Alveolar nitrogen"],"answer_index":0,"explanation":"Increased CO2 and H+ in metabolically active tissues promote oxygen unloading."}
      ],
      "tf":[
        {"statement":"The dissolved oxygen in plasma is the main determinant of blood PO2.","answer":true,"explanation":"PO2 reflects dissolved oxygen, although most total oxygen content is haemoglobin-bound."},
        {"statement":"A rightward shift of the oxygen–haemoglobin dissociation curve indicates increased haemoglobin affinity for oxygen.","answer":false,"explanation":"A right shift indicates reduced affinity and facilitates oxygen unloading."},
        {"statement":"The Haldane effect facilitates carbon dioxide unloading in the lungs when haemoglobin becomes oxygenated.","answer":true,"explanation":"Oxygenation reduces haemoglobin's capacity to carry CO2 and H+, promoting CO2 release."}
      ]
    },
    {
      "n":4,
      "answer":"**(A) Definition and types of hypoxia**\nHypoxia is inadequate oxygen availability or utilisation at the tissue level. It is commonly classified as: (1) hypoxic/hypoxaemic hypoxia, due to low arterial PO2 (for example high altitude, hypoventilation or severe ventilation–perfusion mismatch); (2) anaemic hypoxia, due to reduced haemoglobin concentration or function (for example anaemia or carbon monoxide poisoning); (3) circulatory/stagnant hypoxia, due to inadequate tissue blood flow (for example shock or local ischaemia); and (4) histotoxic hypoxia, in which cells cannot utilise delivered oxygen (for example cyanide poisoning).\n\n**(B) Immediate cardiorespiratory responses to sudden hypoxia**\nA fall in arterial PO2 is detected principally by peripheral chemoreceptors in the carotid bodies and, to a lesser extent, aortic bodies. Their afferent signals travel to respiratory centres in the medulla (via glossopharyngeal and vagal pathways), increasing the drive to breathe. The immediate response is increased rate and depth of ventilation, which raises alveolar ventilation and helps restore alveolar and arterial PO2 when the cause is amenable to ventilation. Hypoxia also activates sympathetic responses, increasing heart rate, myocardial contractility and cardiac output; systemic vasoconstriction helps maintain arterial pressure and perfusion of vital organs. Cerebral and coronary circulations are important exceptions in which local hypoxic vasodilatation tends to increase blood flow. Pulmonary hypoxia causes pulmonary vasoconstriction, diverting blood away from poorly ventilated regions; widespread alveolar hypoxia can therefore increase pulmonary arterial pressure. Chemoreceptor responses are modified by CO2 and pH, and the response depends on severity, duration and cause of hypoxia.\n\n**(C) Implications if compensation fails**\nFailure to restore oxygen delivery or utilisation causes persistent tissue hypoxia and cellular ATP depletion. Anaerobic glycolysis increases lactate and can cause metabolic acidosis. Membrane ion pumps fail, leading to cellular swelling, dysfunction and, if prolonged, cell death. The brain and myocardium are particularly vulnerable: confusion, reduced consciousness, seizures, arrhythmias, myocardial ischaemia, cardiac failure and cardiac arrest may occur. Severe or prolonged hypoxia can cause multi-organ dysfunction and death. Excessive or sustained pulmonary vasoconstriction may produce pulmonary hypertension and strain on the right ventricle. The outcome depends on severity, duration, underlying cause and the effectiveness of oxygen delivery and treatment.",
      "rubric":"Defines tissue-level hypoxia and distinguishes the four principal types with examples; identifies peripheral chemoreceptors and their afferent pathways; explains increased ventilation and sympathetic cardiovascular responses, including the pulmonary vasoconstrictor response to alveolar hypoxia; explains consequences of failed compensation such as ATP depletion, lactic acidosis, organ dysfunction, neurological/cardiac injury and death.",
      "mcqs":[
        {"question":"The principal receptors detecting a fall in arterial oxygen tension are located in the:","options":["Central medulla only","Carotid and aortic bodies","Pulmonary stretch receptors","Atrial walls"],"answer_index":1,"explanation":"Peripheral chemoreceptors in the carotid and aortic bodies respond to low arterial PO2."},
        {"question":"In histotoxic hypoxia, tissue oxygen delivery may be adequate but:","options":["Haemoglobin concentration is always low","Cells cannot effectively utilise the oxygen","Pulmonary ventilation is absent","Pulmonary blood flow is always obstructed"],"answer_index":1,"explanation":"Histotoxic hypoxia results from impaired cellular oxygen utilisation, classically with cyanide poisoning."}
      ],
      "tf":[
        {"statement":"Peripheral chemoreceptors in the carotid bodies respond to a marked fall in arterial PO2.","answer":true,"explanation":"Carotid bodies are the major peripheral sensors of hypoxaemia."},
        {"statement":"Systemic hypoxia normally causes generalised systemic vasoconstriction in every vascular bed, including the brain and heart.","answer":false,"explanation":"Local hypoxia generally causes cerebral and coronary vasodilatation, although sympathetic effects occur elsewhere."},
        {"statement":"Persistent severe tissue hypoxia can cause ATP depletion, lactic acidosis and cell death.","answer":true,"explanation":"Insufficient oxidative metabolism impairs ATP production and promotes anaerobic metabolism and cellular injury."}
      ]
    }
  ]$payload$::jsonb) as p(n integer,answer text,rubric text,mcqs jsonb,tf jsonb)
),
targets as (
  select i.id,i.sort_order,p.answer,p.rubric,p.mcqs,p.tf
  from payload p
  join public.library_collections c on c.source_reference='FUHSO-PHYS-INC-2025-07-30-U22-PHS204-RESP'
  join public.library_items i on i.collection_id=c.id and i.sort_order=p.n
),
answers as (
  insert into public.library_answers(item_id,answer_kind,body,source_attribution,author_label,status)
  select id,'proposed_model',answer,
    'AI-authored educational draft based on the supplied source questions and standard respiratory physiology; not supplied by FUHSO and not an official answer key.',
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
  where not exists(
    select 1 from public.library_derivatives d
    where d.source_item_id=t.id and d.derivative_format='mcq'
      and d.content->>'question'=m.value->>'question'
  )
  returning id
),
tfs as (
  insert into public.library_derivatives(source_item_id,derivative_format,content,generation_method,provenance_notes,review_status)
  select t.id,'true_false',jsonb_build_object('question','Question '||t.sort_order||' · practice set 1','statements',t.tf),
    'AI-authored derivative from source item',
    'Three provisional true/false statements; not copied from the source paper. Faculty review required before approval or release.','draft'
  from targets t
  where not exists(
    select 1 from public.library_derivatives d
    where d.source_item_id=t.id and d.derivative_format='true_false'
      and d.content->>'question'='Question '||t.sort_order||' · practice set 1'
  )
  returning id
)
select (select count(*) from answers) as proposed_answers_inserted,
       (select count(*) from rubrics) as rubrics_inserted,
       (select count(*) from mcqs) as mcq_derivatives_inserted,
       (select count(*) from tfs) as tf_sets_inserted;

do $$
declare a integer; r integer; m integer; t integer;
begin
  select count(*) into a from public.library_answers x
  join public.library_items i on i.id=x.item_id
  join public.library_collections c on c.id=i.collection_id
  where c.source_reference='FUHSO-PHYS-INC-2025-07-30-U22-PHS204-RESP'
    and x.answer_kind='proposed_model' and x.status='draft';
  select count(*) into r from public.library_rubric_criteria x
  join public.library_items i on i.id=x.item_id
  join public.library_collections c on c.id=i.collection_id
  where c.source_reference='FUHSO-PHYS-INC-2025-07-30-U22-PHS204-RESP' and x.status='draft';
  select count(*) into m from public.library_derivatives x
  join public.library_items i on i.id=x.source_item_id
  join public.library_collections c on c.id=i.collection_id
  where c.source_reference='FUHSO-PHYS-INC-2025-07-30-U22-PHS204-RESP'
    and x.derivative_format='mcq' and x.review_status='draft';
  select count(*) into t from public.library_derivatives x
  join public.library_items i on i.id=x.source_item_id
  join public.library_collections c on c.id=i.collection_id
  where c.source_reference='FUHSO-PHYS-INC-2025-07-30-U22-PHS204-RESP'
    and x.derivative_format='true_false' and x.review_status='draft';
  if a<>4 or r<>4 or m<>8 or t<>4 then
    raise exception 'Respiratory enrichment check failed: answers %, rubrics %, MCQs %, T/F sets %; expected 4,4,8,4.',a,r,m,t;
  end if;
end $$;

commit;

select c.source_reference,c.title,c.status,c.rights_status,
  count(distinct i.id) as source_questions,
  count(distinct a.id) filter(where a.answer_kind='proposed_model' and a.status='draft') as proposed_answers,
  count(distinct rc.id) filter(where rc.status='draft') as rubric_criteria,
  count(distinct d.id) filter(where d.derivative_format='mcq' and d.review_status='draft') as mcq_derivatives,
  count(distinct d.id) filter(where d.derivative_format='true_false' and d.review_status='draft') as tf_sets
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
left join public.library_answers a on a.item_id=i.id
left join public.library_rubric_criteria rc on rc.item_id=i.id
left join public.library_derivatives d on d.source_item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2025-07-30-U22-PHS204-RESP'
group by c.id,c.source_reference,c.title,c.status,c.rights_status;

select i.sort_order,i.source_item_label,
  count(distinct a.id) filter(where a.answer_kind='proposed_model' and a.status='draft') as proposed_answers,
  count(distinct rc.id) filter(where rc.status='draft') as rubric_criteria,
  count(distinct d.id) filter(where d.derivative_format='mcq' and d.review_status='draft') as mcqs,
  count(distinct d.id) filter(where d.derivative_format='true_false' and d.review_status='draft') as tf_sets
from public.library_collections c
join public.library_items i on i.collection_id=c.id
left join public.library_answers a on a.item_id=i.id
left join public.library_rubric_criteria rc on rc.item_id=i.id
left join public.library_derivatives d on d.source_item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2025-07-30-U22-PHS204-RESP'
group by i.id,i.sort_order,i.source_item_label
order by i.sort_order;
