-- FUHSO PHS 206 Renal Physiology, Body Fluid Regulation, Skin and Temperature Regulation · 12 May 2025
-- Source-faithful transcription from the supplied assessment image.
-- Source-only import: no answers, rubrics, MCQs or T/F derivatives here.
-- Cohort/year label is transcribed only as "200L MBBS"; no U-code is visible on the paper.
-- Rights remain pending; collection and items remain draft.
begin;

do $$
begin
  if exists (
    select 1 from public.library_collections
    where source_reference='FUHSO-PHYS-INC-2025-05-12-PHS206-RENAL'
  ) then
    raise exception 'PHS 206 paper already imported; inspect existing collection. No changes made.';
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
    'FUHSO PHS 206 Renal Physiology, Body Fluid Regulation, Skin and Temperature Regulation · 2024/2025 CA · 2025-05-12',
    '200L MBBS','2024/2025','Continuous Assessment','2025-05-12',
    'physiology',
    'Federal University of Health Sciences, Otukpo, Benue State, Nigeria · Department of Physiology',
    'FUHSO-PHYS-INC-2025-05-12-PHS206-RENAL',
    'Source supplied as a photograph. Header reads 200L MBBS Continuous Assessment (CA), Course: PHS 206 – Renal Physiology, Body Fluid Regulation, the Skin and Temperature Regulation, 2024/2025 Academic Session, date 12th May 2025. Duration 2 hours 5 minutes. Instructions: answer all and write legibly. Five numbered questions with eleven lettered subparts are visible. The paper does not show a U-cohort code; cohort_label records only the printed 200L MBBS. Marks are printed for the subparts and preserved in the transcription.',
    'pending','all_authenticated','draft'
  )
  returning id
),
payload as (
  select * from jsonb_to_recordset($items$
  [
    {"n":1,"label":"Question 1","prompt":"(A) Write a short note on the functions of the skin (6 marks).\n(B) With the aid of a labeled diagram, describe the regulation of body temperature (14 marks).","topic":"npc-skin-thermoregulation"},
    {"n":2,"label":"Question 2","prompt":"(A) Write an essay on reabsorption and secretion in the proximal tubules (12 marks).\n(B) List the various buffer systems in the body, write a note on the renal buffer system and mention two clinical or applied physiological examples of acid-base balance (8 marks).","topic":"npc-renal-tubular-transport"},
    {"n":3,"label":"Question 3","prompt":"(A) Write a short note on Tubuloglomerular feedback mechanism and its significance in renal autoregulation (10 marks).\n(B) Write a short note on countercurrent multiplier system (10 marks).","topic":"npc-renal-autoregulation"},
    {"n":4,"label":"Question 4","prompt":"(A) Write a short note on micturition reflex (10 marks).\n(B) Write a short note on the abnormalities of micturition (10 marks).","topic":"npc-micturition"},
    {"n":5,"label":"Question 5","prompt":"(A) Write a short note on Body fluid compartments (6 marks).\n(B) Write a short note on the maintenance of water balance in the body (7 marks).\n(C) Write a short note on physiology of edema formation (7 marks).","topic":"npc-body-fluid-balance"}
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
    {"question":1,"n":1,"label":"(A)","body":"Write a short note on the functions of the skin (6 marks)."},
    {"question":1,"n":2,"label":"(B)","body":"With the aid of a labeled diagram, describe the regulation of body temperature (14 marks)."},
    {"question":2,"n":1,"label":"(A)","body":"Write an essay on reabsorption and secretion in the proximal tubules (12 marks)."},
    {"question":2,"n":2,"label":"(B)","body":"List the various buffer systems in the body, write a note on the renal buffer system and mention two clinical or applied physiological examples of acid-base balance (8 marks)."},
    {"question":3,"n":1,"label":"(A)","body":"Write a short note on Tubuloglomerular feedback mechanism and its significance in renal autoregulation (10 marks)."},
    {"question":3,"n":2,"label":"(B)","body":"Write a short note on countercurrent multiplier system (10 marks)."},
    {"question":4,"n":1,"label":"(A)","body":"Write a short note on micturition reflex (10 marks)."},
    {"question":4,"n":2,"label":"(B)","body":"Write a short note on the abnormalities of micturition (10 marks)."},
    {"question":5,"n":1,"label":"(A)","body":"Write a short note on Body fluid compartments (6 marks)."},
    {"question":5,"n":2,"label":"(B)","body":"Write a short note on the maintenance of water balance in the body (7 marks)."},
    {"question":5,"n":3,"label":"(C)","body":"Write a short note on physiology of edema formation (7 marks)."}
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
  where source_reference='FUHSO-PHYS-INC-2025-05-12-PHS206-RENAL'
    and collection_type='incourse' and status='draft' and rights_status='pending';
  select count(*) into q from public.library_items i
  join public.library_collections lc on lc.id=i.collection_id
  where lc.source_reference='FUHSO-PHYS-INC-2025-05-12-PHS206-RENAL'
    and i.status='draft';
  select count(*) into p from public.library_item_parts ip
  join public.library_items i on i.id=ip.item_id
  join public.library_collections lc on lc.id=i.collection_id
  where lc.source_reference='FUHSO-PHYS-INC-2025-05-12-PHS206-RENAL'
    and ip.status='draft';
  if c<>1 then raise exception 'Expected 1 draft PHS206 collection; found %.',c; end if;
  if q<>5 then raise exception 'Expected 5 source questions; found %.',q; end if;
  if p<>11 then raise exception 'Expected 11 source subparts; found %.',p; end if;
end $$;

commit;

select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,
       count(distinct i.id) as source_questions,
       count(distinct ip.id) as source_subparts
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2025-05-12-PHS206-RENAL'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;

select i.sort_order,i.source_item_label,count(ip.id) as source_subparts
from public.library_collections c
join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2025-05-12-PHS206-RENAL'
group by i.id,i.sort_order,i.source_item_label
order by i.sort_order;
