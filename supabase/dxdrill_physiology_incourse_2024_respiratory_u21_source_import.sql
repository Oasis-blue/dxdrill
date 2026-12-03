-- FUHSO U21 200L MBBS Continuous Assessment in Respiratory Physiology (PHY 204)
-- Sitting date: 17 September 2024 · Academic session: 2024/2025
-- Source-only import transcribed from supplied one-page photograph.
-- Instruction: Answer any four questions. Duration: 1 hour 30 minutes.
-- Rights pending; draft until reviewed/cleared.
begin;
do $$
begin
 if exists(select 1 from public.library_collections where source_reference='FUHSO-PHYS-INC-2024-09-17-U21-PHS204-RESP')
 then raise exception 'U21 PHS204 Respiratory CA already imported; inspect existing collection. No changes made.'; end if;
end $$;
with new_collection as (
 insert into public.library_collections(
  collection_type,title,cohort_label,academic_year,session_label,sitting_date,
  subject_id,source_attribution,source_reference,provenance_notes,
  rights_status,audience_scope,status
 )
 values(
  'incourse','FUHSO Respiratory Physiology (PHY 204) Continuous Assessment · 2024-09-17',
  'U21','2024/2025','200L MBBS · Continuous Assessment','2024-09-17',
  'physiology',
  'Federal University of Health Sciences, Otukpo, Benue State, Nigeria · Department of Physiology',
  'FUHSO-PHYS-INC-2024-09-17-U21-PHS204-RESP',
  'Source file: Respiratory U21.jpg. One-page 200L MBBS Continuous Assessment (CA) in Respiratory Physiology (PHY 204), dated 17 September 2024, 2024/2025 academic session. Instruction: Answer any four questions. Duration: 1 hour 30 minutes. Five questions are visible. The original page includes a hand-drawn lung sketch beside the questions; it is not treated as a formally labelled question subpart.',
  'pending','all_authenticated','draft'
 ) returning id
),
payload as (
 select * from jsonb_to_recordset($items$
[{"n":1,"label":"Question 1","prompt":"With the aid of an annotated diagram, describe the pleura/pleural cavity and add a short note on the clinical correlates.","topic":"pr-respiratory-mechanics"},{"n":2,"label":"Question 2","prompt":"What are pulmonary dead spaces? Comment on the types of dead spaces and their clinical importance.","topic":"pr-pulmonary-function-tests"},{"n":3,"label":"Question 3","prompt":"Briefly describe the oxy-haemoglobin dissociation curve.","topic":"pr-oxygen-transport"},{"n":4,"label":"Question 4","prompt":"Write an essay on surfactant and the clinical aspects of surfactant deficiency.","topic":"pr-respiratory-mechanics"},{"n":5,"label":"Question 5","prompt":"Write an essay on the chemical control of respiration with the applied physiology.","topic":"pr-control-of-respiration"}]
$items$::jsonb) as p(n integer,label text,prompt text,topic text)
),
inserted as (
 insert into public.library_items(collection_id,sort_order,item_format,prompt,subject_id,topic_id,source_item_label,status)
 select c.id,p.n,'essay',p.prompt,'physiology',p.topic,p.label,'draft'
 from new_collection c cross join payload p returning id,sort_order
)
select count(*) as imported_source_questions from inserted;
do $$
declare c integer; q integer;
begin
 select count(*) into c from public.library_collections where source_reference='FUHSO-PHYS-INC-2024-09-17-U21-PHS204-RESP' and collection_type='incourse' and status='draft' and rights_status='pending';
 select count(*) into q from public.library_items i join public.library_collections lc on lc.id=i.collection_id where lc.source_reference='FUHSO-PHYS-INC-2024-09-17-U21-PHS204-RESP' and i.status='draft';
 if c<>1 then raise exception 'Expected 1 draft collection; found %.',c; end if;
 if q<>5 then raise exception 'Expected 5 source questions; found %.',q; end if;
end $$;
commit;
select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,count(i.id) as source_questions
from public.library_collections c left join public.library_items i on i.collection_id=c.id
where c.source_reference='FUHSO-PHYS-INC-2024-09-17-U21-PHS204-RESP'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;
select i.sort_order,i.source_item_label,i.prompt from public.library_collections c
join public.library_items i on i.collection_id=c.id
where c.source_reference='FUHSO-PHYS-INC-2024-09-17-U21-PHS204-RESP' order by i.sort_order;
