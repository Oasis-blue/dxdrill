-- FUHSO U20 Physiology in-course source import
-- End-of-course assessment, 4 May 2023 (Cardiovascular Physiology).
-- Source-faithful draft transcription; no answers/derivatives in this source-only import.
-- Rights remain pending. ECG image is required but is not embedded in this SQL;
-- attach the original ECG crop/media asset before publishing or presenting Q2.
begin;

do $$
begin
  if exists (
    select 1 from public.library_collections
    where source_reference = 'FUHSO-PHYS-INC-2023-05-04-U20'
  ) then
    raise exception 'Physiology in-course source already imported; inspect existing collection. No changes made.';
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
    'FUHSO Physiology End-of-Course Assessment · Cardiovascular · 2023-05-04',
    'U20','2022/2023','First Semester · End-of-Course Assessment','2023-05-04',
    'physiology',
    'Federal University of Health Sciences, Otukpo, Nigeria · College of Medicine · Department of Physiology',
    'FUHSO-PHYS-INC-2023-05-04-U20',
    'Source: U20 PHYS 1st Semester End of Course Assessment Test, 04-05-23.pdf. One-page paper; printed title: End of course assessment test; Paper 1; duration 1 hour 10 minutes. Source transcription reconciled from batches 19 and 41: use Batch 41 hierarchy for ECG subparts and retain the ECG image requirement. Restore the word autoregulation in Short Essay Q5 based on the source scan. No selection instruction is visible; do not infer compulsory/optional status. Handwritten ticks/circles excluded. Source-only ingestion; no answer key implied.',
    'pending','all_authenticated','draft'
  )
  returning id
),
payload as (
  select * from jsonb_to_recordset($items$
  [
    {"n":1,"label":"Long essay 1","prompt":"Discuss the electrocardiographic changes associated with disturbance in extracellular electrolytes in humans. [10 marks]","topic":"npc-ecg"},
    {"n":2,"label":"Long essay 2","prompt":"Define arterial blood pressure. Explain in detail the short and long-term regulatory mechanisms in maintenance of arterial blood pressure in healthy persons. [10 marks]","topic":"npc-blood-pressure-regulation"},
    {"n":3,"label":"Long essay 3","prompt":"Define cardiac cycle. Describe the various events of the cardiac cycle with pressure and volume changes. [10 marks]","topic":"npc-cardiac-cycle"},
    {"n":4,"label":"Long essay 4","prompt":"Define electrocardiogram. Describe the waves, segments and intervals of normal ECG. Add a note on the leads. [10 marks]","topic":"npc-ecg"},
    {"n":5,"label":"Long essay 5","prompt":"Write an essay on the pathophysiology of shock. [10 marks]","topic":"npc-cardiovascular-shock"},
    {"n":6,"label":"Short essay 1","prompt":"Define all-or-none law. Write a short note on the mechanism of cardiac contraction. [6 marks]","topic":"npc-cardiac-muscle"},
    {"n":7,"label":"Short essay 2","prompt":"Using the above ECG tracing determine: [5 marks] [SOURCE MEDIA REQUIRED: the printed ECG tracing positioned immediately above this question is essential to answer it; attach the source ECG image/crop before release.]","topic":"npc-ecg"},
    {"n":8,"label":"Short essay 3","prompt":"Write a short note on heart sounds. List 5 important pulsation sites. [6 marks]","topic":"npc-heart-sounds"},
    {"n":9,"label":"Short essay 4","prompt":"What is cardiac output? Highlight factors that determine cardiac output. [5 marks]","topic":"npc-cardiac-output"},
    {"n":10,"label":"Short essay 5","prompt":"Write a short note on autoregulation highlighting its effect on cerebral, renal and coronary circulation. [8 marks]","topic":"npc-cardiovascular-regulation"}
  ]$items$::jsonb) as p(n integer,label text,prompt text,topic text)
),
inserted as (
  insert into public.library_items(collection_id,sort_order,item_format,prompt,subject_id,topic_id,source_item_label,status)
  select c.id,p.n,'essay',p.prompt,'physiology',p.topic,p.label,'draft'
  from new_collection c cross join payload p
  returning id,sort_order
),
q2 as (
  select id from inserted where sort_order=7
),
parts as (
  insert into public.library_item_parts(item_id,sort_order,part_type,heading,body,status)
  select q.id,v.n,'prompt',v.label,v.body,'draft'
  from q2 q
  cross join (values
    (1,'i','Rhythm'),
    (2,'ii','Heart rate'),
    (3,'iii','PR interval'),
    (4,'iv','RR interval'),
    (5,'v','QT interval')
  ) as v(n,label,body)
  returning id
)
select (select count(*) from inserted) as imported_questions,
       (select count(*) from parts) as imported_ecg_subparts;

do $$
declare c integer; q integer; p integer;
begin
  select count(*) into c from public.library_collections
  where source_reference='FUHSO-PHYS-INC-2023-05-04-U20'
    and collection_type='incourse' and status='draft' and rights_status='pending';
  select count(*) into q from public.library_items i
  join public.library_collections lc on lc.id=i.collection_id
  where lc.source_reference='FUHSO-PHYS-INC-2023-05-04-U20' and i.status='draft';
  select count(*) into p from public.library_item_parts ip
  join public.library_items i on i.id=ip.item_id
  join public.library_collections lc on lc.id=i.collection_id
  where lc.source_reference='FUHSO-PHYS-INC-2023-05-04-U20' and i.sort_order=7;
  if c<>1 then raise exception 'Expected 1 draft collection; found %.',c; end if;
  if q<>10 then raise exception 'Expected 10 source questions; found %.',q; end if;
  if p<>5 then raise exception 'Expected 5 ECG subparts; found %.',p; end if;
end $$;

commit;

select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,
       count(distinct i.id) as source_questions,
       count(distinct ip.id) as ecg_subparts
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id and i.sort_order=7
where c.source_reference='FUHSO-PHYS-INC-2023-05-04-U20'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;
