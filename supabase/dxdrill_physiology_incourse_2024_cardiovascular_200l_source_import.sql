-- FUHSO Cardiovascular System Continuous Assessment · 8 November 2024
-- Source-faithful transcription from the supplied single-page image.
-- Source-only import: no answers, rubrics, MCQs or T/F derivatives here.
-- Rights remain pending; collection and items remain draft.
begin;

do $$
begin
  if exists (
    select 1 from public.library_collections
    where source_reference='FUHSO-PHYS-INC-2024-11-08-CARDIO-200L'
  ) then
    raise exception 'Cardiovascular paper already imported; inspect existing collection. No changes made.';
  end if;
end $$;

with new_collection as (
  insert into public.library_collections(
    collection_type,title,cohort_label,academic_year,session_label,sitting_date,
    subject_id,source_attribution,source_reference,provenance_notes,
    rights_status,audience_scope,status
  )
  values(
    'incourse',
    'FUHSO Cardiovascular System Continuous Assessment · 200L MBBS · 2022/2023 set · 2024-11-08',
    '200L MBBS · 2022/2023 set','2022/2023','Continuous Assessment','2024-11-08',
    'physiology',
    'Federal University of Health Sciences, Otukpo, Benue State, Nigeria · Department of Physiology',
    'FUHSO-PHYS-INC-2024-11-08-CARDIO-200L',
    'Source file: U22 PHYS CVS 1st Semester, Nov-2024 (1).jpeg. Supplied single-page photograph. Header reads Continuous Assessment (CA) in Cardiovascular System for 200L MBBS Program (2022/2023 Set), dated 8th Nov., 2024. Duration: 2 hours. Instruction: answer any four questions. Six numbered questions are visible. Question 4 contains three lettered conditions; Question 6 asks about ECG intervals, precordial lead placement and extracellular electrolyte effects. The printed second condition marker in Question 4 appears as “(b)” again before “Sudden sit to stand switch”; this source wording/label is preserved in the subpart transcription.',
    'pending','all_authenticated','draft'
  )
  returning id
),
payload as (
  select * from jsonb_to_recordset($items$
  [
    {"n":1,"label":"Question 1","prompt":"Write a short note on the pathophysiology of shock with emphasis on the compensatory mechanisms.","topic":"npc-cardiovascular-shock"},
    {"n":2,"label":"Question 2","prompt":"Briefly describe the roles of capillaries in tissue fluid formation and absorption.","topic":"npc-microcirculation"},
    {"n":3,"label":"Question 3","prompt":"Write a short note on the fetal circulation.","topic":"npc-fetal-circulation"},
    {"n":4,"label":"Question 4","prompt":"Write short notes on cardiovascular adjustments in the following conditions:\n(a) Isotonic exercise\n(b) Sudden sit to stand switch\n(c) Pregnancy.","topic":"npc-cardiovascular-adjustments"},
    {"n":5,"label":"Question 5","prompt":"Write an essay on the short and long term regulations of blood pressure.","topic":"npc-blood-pressure-regulation"},
    {"n":6,"label":"Question 6","prompt":"Describe the electrocardiogram (ECG) with emphasis on the ECG intervals, placement of precordial leads and the effect of extracellular electrolytes on ECG.","topic":"npc-electrocardiography"}
  ]$items$::jsonb) as p(n integer,label text,prompt text,topic text)
),
inserted as (
  insert into public.library_items(collection_id,sort_order,item_format,prompt,subject_id,topic_id,source_item_label,status)
  select c.id,p.n,'essay',p.prompt,'physiology',p.topic,p.label,'draft'
  from new_collection c cross join payload p
  returning id,sort_order
),
parts_payload as (
  select * from jsonb_to_recordset($parts$
  [
    {"question":1,"n":1,"label":"Instruction 1","body":"Write a short note on the pathophysiology of shock with emphasis on the compensatory mechanisms."},
    {"question":2,"n":1,"label":"Instruction 1","body":"Briefly describe the roles of capillaries in tissue fluid formation and absorption."},
    {"question":3,"n":1,"label":"Instruction 1","body":"Write a short note on the fetal circulation."},
    {"question":4,"n":1,"label":"(a)","body":"Isotonic exercise."},
    {"question":4,"n":2,"label":"(b)","body":"Sudden sit to stand switch."},
    {"question":4,"n":3,"label":"(c)","body":"Pregnancy."},
    {"question":5,"n":1,"label":"Instruction 1","body":"Write an essay on the short and long term regulations of blood pressure."},
    {"question":6,"n":1,"label":"Instruction 1","body":"Describe the electrocardiogram (ECG) with emphasis on the ECG intervals."},
    {"question":6,"n":2,"label":"Instruction 2","body":"Describe the placement of precordial leads."},
    {"question":6,"n":3,"label":"Instruction 3","body":"Describe the effect of extracellular electrolytes on ECG."}
  ]$parts$::jsonb) as p(question integer,n integer,label text,body text)
),
parts as (
  insert into public.library_item_parts(item_id,sort_order,part_type,heading,body,status)
  select i.id,p.n,'prompt',p.label,p.body,'draft'
  from inserted i join parts_payload p on p.question=i.sort_order
  returning id
)
select
  (select count(*) from inserted) as imported_source_questions,
  (select count(*) from parts) as imported_source_subparts;

do $$
declare c integer; q integer; p integer;
begin
  select count(*) into c from public.library_collections
  where source_reference='FUHSO-PHYS-INC-2024-11-08-CARDIO-200L'
    and collection_type='incourse' and status='draft' and rights_status='pending';
  select count(*) into q from public.library_items i
  join public.library_collections lc on lc.id=i.collection_id
  where lc.source_reference='FUHSO-PHYS-INC-2024-11-08-CARDIO-200L'
    and i.status='draft';
  select count(*) into p from public.library_item_parts ip
  join public.library_items i on i.id=ip.item_id
  join public.library_collections lc on lc.id=i.collection_id
  where lc.source_reference='FUHSO-PHYS-INC-2024-11-08-CARDIO-200L'
    and ip.status='draft';
  if c<>1 then raise exception 'Expected 1 draft Cardiovascular collection; found %.',c; end if;
  if q<>6 then raise exception 'Expected 6 source questions; found %.',q; end if;
  if p<>10 then raise exception 'Expected 10 source subparts; found %.',p; end if;
end $$;

commit;

select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,
       count(distinct i.id) as source_questions,
       count(distinct ip.id) as source_subparts
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-11-08-CARDIO-200L'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;

select i.sort_order,i.source_item_label,count(ip.id) as source_subparts
from public.library_collections c
join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-11-08-CARDIO-200L'
group by i.id,i.sort_order,i.source_item_label
order by i.sort_order;
