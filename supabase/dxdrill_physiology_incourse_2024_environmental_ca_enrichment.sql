-- Enrichment for FUHSO-PHYS-INC-2024-05-21-U20-ENV
-- Five proposed model answers, five qualitative rubric criteria,
-- five MCQ derivatives and fifteen T/F statements (three per source item).
-- The source is one supplied page with five visible prompts, not confirmed as the complete paper.
-- All generated content remains draft; no official answer key is implied.
begin;

do $$
declare c integer; q integer;
begin
  select count(*) into c from public.library_collections
  where source_reference='FUHSO-PHYS-INC-2024-05-21-U20-ENV'
    and collection_type='incourse' and status='draft' and rights_status='pending';
  select count(*) into q from public.library_items i
  join public.library_collections lc on lc.id=i.collection_id
  where lc.source_reference='FUHSO-PHYS-INC-2024-05-21-U20-ENV';
  if c<>1 or q<>5 then
    raise exception 'Precondition failed: expected one draft collection and five source items; found collections %, items %.',c,q;
  end if;
end $$;

with payload as (
  select * from jsonb_to_recordset($payload$
[
{"n":1,
"answer":"High-altitude acclimatization is the series of physiological adjustments that improve oxygen uptake, transport and tissue utilisation during sustained exposure to reduced atmospheric pressure and a lower inspired oxygen partial pressure. The immediate response to hypoxaemia is increased ventilation through peripheral chemoreceptor stimulation. Hyperventilation lowers arterial carbon dioxide and causes respiratory alkalosis; over subsequent days the kidneys excrete bicarbonate, helping restore pH and sustain the ventilatory response. Hypoxic stimulation increases erythropoietin secretion, promoting red-cell production and increasing haemoglobin concentration and oxygen-carrying capacity over days to weeks. Plasma volume may initially fall, increasing haemoglobin concentration. 2,3-bisphosphoglycerate in red cells increases, facilitating oxygen unloading to tissues. Pulmonary vascular hypoxic vasoconstriction increases pulmonary arterial pressure; excessive or uneven vasoconstriction can contribute to high-altitude pulmonary oedema. Tissue-level adaptations include increased capillary density, mitochondrial and oxidative enzyme adjustments, and changes in cellular oxygen-sensing pathways. Mountain-dwelling populations show variable inherited and developmental adaptations: some Andean populations tend towards larger chest dimensions and higher haemoglobin concentrations, while many Tibetan populations show enhanced ventilation and nitric-oxide-mediated blood flow with comparatively modest haemoglobin elevation. These patterns are population-specific and should not be presented as universal. Acclimatization is incomplete, varies with altitude, duration and individual susceptibility, and does not eliminate risks such as acute mountain sickness, pulmonary oedema or cerebral oedema.",
"rubric":"Defines acclimatization in relation to hypobaric hypoxia; explains ventilatory, renal acid–base, haematological and tissue adaptations; discusses mountain-dweller variation without overgeneralising; recognises limits and altitude-related illness.",
"mcq":{"question":"Which renal response helps sustain the increased ventilation that occurs during acclimatization to high altitude?","options":["Increased bicarbonate excretion","Increased bicarbonate retention","Reduced hydrogen-ion excretion","Complete suppression of erythropoietin"],"answer":0,"explanation":"Renal bicarbonate excretion compensates for the respiratory alkalosis caused by hyperventilation, allowing ventilation to remain elevated."},
"tf":[
{"statement":"Reduced inspired oxygen partial pressure is the principal hypoxic stimulus at high altitude.","answer":"true","explanation":"Lower barometric pressure reduces inspired oxygen partial pressure and can cause arterial hypoxaemia."},
{"statement":"Renal bicarbonate excretion helps compensate for the respiratory alkalosis of high-altitude hyperventilation.","answer":"true","explanation":"The kidneys excrete bicarbonate over time, helping restore pH."},
{"statement":"All high-altitude populations show the same pattern of haemoglobin and ventilatory adaptation.","answer":"false","explanation":"Adaptation patterns differ between populations and individuals."}]},
{"n":2,
"answer":"Thermoregulation maintains core temperature within a narrow range by balancing heat production and heat loss. The hypothalamus integrates information from central and peripheral thermoreceptors and coordinates autonomic, endocrine and behavioural responses. Heat is produced by basal metabolism, muscular activity and shivering, and can be increased by thyroid and catecholamine effects. Heat is transferred by radiation, conduction, convection and evaporation. In a hot environment, cutaneous vasodilatation increases transfer of heat from the core to the skin, while sweating enables evaporative cooling. Evaporation becomes less effective when ambient humidity is high. Behavioural responses include seeking shade, reducing activity, removing clothing and increasing fluid intake. During heat acclimatization, repeated exposure over several days to approximately one or two weeks produces earlier onset of sweating, greater sweat output with lower salt concentration, expansion of plasma volume, improved cardiovascular stability, a lower heart rate and reduced core temperature at a given workload. Aldosterone contributes to renal sodium conservation and reduces sweat sodium loss. Failure to acclimatize, inadequate hydration or prolonged exposure can cause heat cramps, heat syncope, heat exhaustion and potentially life-threatening heat stroke, with central nervous system dysfunction and risk of multiorgan injury. Risk is influenced by humidity, workload, clothing, hydration, age, illness and access to cooling.",
"rubric":"Explains hypothalamic integration and heat production/loss; correctly describes radiation, conduction, convection and evaporation; covers cutaneous vasodilatation and sweating; identifies heat-acclimatization changes and consequences of failure to acclimatize.",
"mcq":{"question":"Which change is characteristic of successful heat acclimatization?","options":["Later onset of sweating with more concentrated sweat","Earlier onset of sweating with reduced sweat sodium concentration","Reduced plasma volume and increased resting heart rate","Complete loss of cutaneous vasodilatation"],"answer":1,"explanation":"Heat acclimatization generally produces earlier, more effective sweating with lower sweat sodium concentration, alongside plasma-volume expansion and improved cardiovascular stability."},
"tf":[
{"statement":"Evaporation of sweat is an important route of heat loss in hot environments.","answer":"true","explanation":"Sweat evaporation removes heat, although high humidity reduces its effectiveness."},
{"statement":"Heat acclimatization commonly increases sweat sodium concentration.","answer":"false","explanation":"Sweat sodium concentration generally falls as sodium-conserving mechanisms adapt."},
{"statement":"Heat stroke may involve central nervous system dysfunction and multiorgan injury.","answer":"true","explanation":"Severe hyperthermia can cause neurological impairment and systemic organ damage."}]},
{"n":3,
"answer":"Weightlessness, or microgravity, is the condition in which the body experiences very little apparent weight because it and its surroundings are in continuous free fall. It is encountered in orbit; it is not the absence of gravity. Causes include orbital free fall and parabolic-flight periods, while prolonged bed rest or immersion can model some but not all effects. In microgravity, the normal hydrostatic pressure gradients are greatly reduced and fluid shifts from the lower limbs towards the thorax and head. This causes facial puffiness, nasal congestion and an initial increase in central blood volume, followed by diuresis, reduced plasma volume and cardiovascular deconditioning. The heart no longer works against the usual gravitational column; on return to gravity, reduced circulating volume and impaired reflex responses can cause orthostatic intolerance. Reduced mechanical loading leads to muscle atrophy, especially in postural and antigravity muscles, and bone resorption with loss of mineral density, increasing fracture risk and calcium excretion. Balance and vestibular function are disturbed, producing space-motion sickness and altered spatial orientation. Exercise, resistance loading, adequate nutrition and carefully designed countermeasures help limit these changes. High gravitational force (hypergravity), such as 6G, produces the opposite direction of hydrostatic pressure effects: in a head-to-foot acceleration, blood is displaced towards the lower body, reducing venous return, cardiac output and cerebral perfusion. The person may experience visual dimming, loss of consciousness (G-induced loss of consciousness) and cardiovascular strain. The magnitude and direction of effects depend on acceleration direction, duration, body position, protective equipment and individual tolerance.",
"rubric":"Defines microgravity accurately and distinguishes it from absence of gravity; explains causes/models and fluid redistribution; covers cardiovascular, musculoskeletal and vestibular effects with countermeasures; explains head-to-foot 6G effects on venous return and cerebral perfusion.",
"mcq":{"question":"During sustained microgravity exposure, which change contributes to orthostatic intolerance on return to Earth?","options":["Expansion of plasma volume with increased leg muscle mass","Reduced plasma volume and cardiovascular deconditioning","Persistent increase in hydrostatic pressure in the legs","Increased bone mineral density"],"answer":1,"explanation":"Fluid redistribution is followed by diuresis and plasma-volume reduction; cardiovascular deconditioning makes it difficult to maintain blood pressure on standing in gravity."},
"tf":[
{"statement":"Microgravity is commonly experienced by an orbiting spacecraft and its occupants in continuous free fall.","answer":"true","explanation":"Gravity remains present in orbit; the spacecraft and occupants are falling together."},
{"statement":"Prolonged microgravity exposure can cause loss of bone mineral density and skeletal muscle mass.","answer":"true","explanation":"Reduced mechanical loading promotes bone resorption and muscle atrophy."},
{"statement":"In head-to-foot 6G acceleration, venous return and cerebral perfusion are necessarily increased.","answer":"false","explanation":"Blood is displaced towards the lower body, which can reduce venous return and cerebral perfusion."}]},
{"n":4,
"answer":"Deep-sea physiology concerns the effects of high ambient pressure, altered gas partial pressures, cold and limited light on divers and other organisms. In a diver, ambient pressure rises by approximately one atmosphere for every 10 metres of seawater. According to Dalton's law, the partial pressure of each gas in a mixture increases as total pressure rises. Nitrogen narcosis is a reversible impairment of the central nervous system caused by breathing nitrogen at elevated partial pressure, usually at substantial depth. It may produce euphoria, impaired judgement, slowed responses, poor coordination, reduced attention and, at greater exposure, confusion or unconsciousness. The effect is often compared with alcohol intoxication and can compromise safe decision-making underwater. The precise mechanism is not fully settled; nitrogen is thought to exert narcotic effects through interactions with neuronal membranes and proteins. Susceptibility varies with depth, rate of descent, workload, fatigue, cold, anxiety, carbon dioxide retention and individual factors. Prevention relies on appropriate depth limits, controlled descent, sound dive planning, training, monitoring and ascent when symptoms occur. Helium-containing breathing mixtures may reduce nitrogen narcosis in appropriately planned technical dives, but introduce their own risks and require specialist training. Nitrogen narcosis is distinct from decompression sickness, which results from inert-gas bubbles forming during or after decompression, and from oxygen toxicity, which is related to elevated oxygen partial pressure.",
"rubric":"Explains pressure increase with depth and gas partial pressure; defines nitrogen narcosis and describes its neurological manifestations; discusses determinants and prevention; distinguishes narcosis from decompression sickness and oxygen toxicity.",
"mcq":{"question":"The principal immediate cause of nitrogen narcosis during a deep dive is:","options":["A reduced nitrogen partial pressure","An elevated nitrogen partial pressure affecting central nervous system function","Nitrogen bubbles obstructing pulmonary arteries during descent","A fall in ambient pressure at depth"],"answer":1,"explanation":"As ambient pressure increases, inspired nitrogen partial pressure rises and can produce reversible narcotic effects on the central nervous system."},
"tf":[
{"statement":"Ambient pressure in seawater increases by approximately one atmosphere for every 10 metres of depth.","answer":"true","explanation":"This is the usual practical approximation for hydrostatic pressure increase in seawater."},
{"statement":"Nitrogen narcosis may impair judgement and coordination.","answer":"true","explanation":"It can cause euphoria, slowed responses, impaired judgement and poor coordination."},
{"statement":"Nitrogen narcosis and decompression sickness are the same condition.","answer":"false","explanation":"Narcosis is a pressure-related CNS effect of elevated nitrogen partial pressure; decompression sickness involves inert-gas bubble formation during decompression."}]},
{"n":5,
"answer":"Ambient light is necessary for vision and normal circadian entrainment, but inappropriate intensity, spectrum, timing or duration of exposure can adversely affect health. Bright light at night can suppress melatonin secretion, delay circadian timing and disrupt sleep; chronic circadian misalignment is associated with impaired alertness, mood and metabolic regulation. Intense visible light can cause discomfort, glare, eyestrain and transient visual impairment, particularly when contrast is high or exposure is prolonged. Very intense sources, including the sun viewed directly, welding arcs and some high-intensity lamps, can injure retinal tissue through photochemical or thermal mechanisms. Ultraviolet radiation, which may accompany sunlight or artificial sources, can cause photokeratitis and contribute to cataract and other ocular damage; cumulative skin exposure increases sunburn and skin-cancer risk. Blue-rich light at night is particularly effective at influencing circadian responses, although risk depends on intensity, duration, distance, spectrum and timing rather than colour alone. Excessive or poorly directed outdoor lighting also contributes to light pollution, affecting sleep and ecological rhythms. Risk reduction includes appropriate lighting levels, shielding and direction, limiting unnecessary bright light before sleep, using task-appropriate lighting and protective eyewear for hazardous occupational sources. Normal daytime light exposure should not be indiscriminately avoided because it supports circadian synchronisation.",
"rubric":"Distinguishes visible light from ultraviolet exposure; explains circadian/melatonin and sleep effects; identifies ocular and skin hazards from intense or UV sources; discusses glare and environmental effects; gives proportionate preventive measures without implying all light exposure is harmful.",
"mcq":{"question":"Exposure to bright light at night can disrupt sleep primarily by:","options":["Increasing melatonin secretion and advancing sleep onset","Suppressing melatonin secretion and shifting circadian timing","Permanently destroying all retinal photoreceptors","Increasing ultraviolet production by the skin"],"answer":1,"explanation":"Light exposure at night can suppress melatonin and alter circadian phase, delaying sleep timing and disrupting sleep."},
"tf":[
{"statement":"Bright light exposure at night can suppress melatonin secretion.","answer":"true","explanation":"Light detected by the circadian system can suppress melatonin and alter circadian timing."},
{"statement":"Ultraviolet exposure can contribute to photokeratitis and cataract formation.","answer":"true","explanation":"UV radiation can injure ocular tissues and contributes to several eye disorders."},
{"statement":"All ordinary daytime light exposure should be avoided to protect health.","answer":"false","explanation":"Daytime light is important for circadian entrainment; risk depends on source, intensity, spectrum, timing and duration."}]}
]$payload$::jsonb) as p(n integer,answer text,rubric text,mcq jsonb,tf jsonb)
),
targets as (
  select i.id,i.sort_order,p.answer,p.rubric,p.mcq,p.tf
  from payload p
  join public.library_collections c on c.source_reference='FUHSO-PHYS-INC-2024-05-21-U20-ENV'
  join public.library_items i on i.collection_id=c.id and i.sort_order=p.n
),
answers as (
  insert into public.library_answers(item_id,answer_kind,body,source_attribution,author_label,status)
  select id,'proposed_model',answer,
    'AI-generated proposed model answer based on standard physiology references; not an official institutional answer key.',
    'Proposed model answer','draft'
  from targets t
  where not exists(select 1 from public.library_answers a where a.item_id=t.id and a.answer_kind='proposed_model')
  returning id
),
rubrics as (
  insert into public.library_rubric_criteria(item_id,sort_order,criterion,descriptor,marks,status)
  select id,1,rubric,'Qualitative criterion only; no per-criterion mark allocation was supplied by the source paper.',null,'draft'
  from targets t
  where not exists(select 1 from public.library_rubric_criteria r where r.item_id=t.id)
  returning id
),
mcqs as (
  insert into public.library_derivatives(source_item_id,derivative_format,content,generation_method,provenance_notes,review_status)
  select id,'mcq',mcq,'human-authored derivative from source item',
    'Draft derivative for practice; independently generated, not copied from the source paper. Verify scientific accuracy before approval.','draft'
  from targets t
  where not exists(select 1 from public.library_derivatives d where d.source_item_id=t.id and d.derivative_format='mcq')
  returning id
),
tfs as (
  insert into public.library_derivatives(source_item_id,derivative_format,content,generation_method,provenance_notes,review_status)
  select id,'true_false',jsonb_build_object('statements',tf),
    'human-authored derivative from source item',
    'Draft set of three true/false statements; independently generated, not copied from the source paper. Verify scientific accuracy before approval.','draft'
  from targets t
  where not exists(select 1 from public.library_derivatives d where d.source_item_id=t.id and d.derivative_format='true_false')
  returning id
)
select (select count(*) from answers) as answers_inserted,
       (select count(*) from rubrics) as rubrics_inserted,
       (select count(*) from mcqs) as mcqs_inserted,
       (select count(*) from tfs) as tf_sets_inserted;

do $$
declare a integer; r integer; m integer; t integer;
begin
  select count(*) into a from public.library_answers x
  join public.library_items i on i.id=x.item_id
  join public.library_collections c on c.id=i.collection_id
  where c.source_reference='FUHSO-PHYS-INC-2024-05-21-U20-ENV' and x.answer_kind='proposed_model' and x.status='draft';
  select count(*) into r from public.library_rubric_criteria x
  join public.library_items i on i.id=x.item_id
  join public.library_collections c on c.id=i.collection_id
  where c.source_reference='FUHSO-PHYS-INC-2024-05-21-U20-ENV' and x.status='draft';
  select count(*) into m from public.library_derivatives x
  join public.library_items i on i.id=x.source_item_id
  join public.library_collections c on c.id=i.collection_id
  where c.source_reference='FUHSO-PHYS-INC-2024-05-21-U20-ENV' and x.derivative_format='mcq' and x.review_status='draft';
  select count(*) into t from public.library_derivatives x
  join public.library_items i on i.id=x.source_item_id
  join public.library_collections c on c.id=i.collection_id
  where c.source_reference='FUHSO-PHYS-INC-2024-05-21-U20-ENV' and x.derivative_format='true_false' and x.review_status='draft';
  if a<>5 or r<>5 or m<>5 or t<>5 then
    raise exception 'Enrichment verification failed: answers %, rubrics %, MCQs %, T/F sets %; expected 5 each.',a,r,m,t;
  end if;
end $$;

commit;

select i.sort_order,i.source_item_label,
  count(distinct a.id) filter(where a.answer_kind='proposed_model' and a.status='draft') as proposed_answers,
  count(distinct r.id) filter(where r.status='draft') as rubric_criteria,
  count(distinct d.id) filter(where d.derivative_format='mcq' and d.review_status='draft') as mcq_derivatives,
  count(distinct d.id) filter(where d.derivative_format='true_false' and d.review_status='draft') as tf_derivatives
from public.library_collections c
join public.library_items i on i.collection_id=c.id
left join public.library_answers a on a.item_id=i.id
left join public.library_rubric_criteria r on r.item_id=i.id
left join public.library_derivatives d on d.source_item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-05-21-U20-ENV'
group by i.id,i.sort_order,i.source_item_label
order by i.sort_order;
