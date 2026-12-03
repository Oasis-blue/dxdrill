-- FUHSO U23 PHS 201 Introduction to Physiology Continuous Assessment · 26 January 2026
-- Source-faithful transcription from the supplied one-page photograph.
-- Source-only import: no proposed answers, rubrics, MCQs or T/F derivatives here.
-- The paper contains two numbered essay questions and seven lettered subparts.
-- Rights remain pending; collection and items remain draft.
begin;

do $$
begin
  if exists (
    select 1 from public.library_collections
    where source_reference='FUHSO-PHYS-INC-2026-01-26-U23-PHS201'
  ) then
    raise exception 'PHS 201 U23 assessment already imported; inspect existing collection. No changes made.';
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
    'FUHSO Introduction to Physiology (PHS 201) Continuous Assessment · 2026-01-26',
    'U23','2025/2026','First Semester · Continuous Assessment','2026-01-26',
    'physiology',
    'Federal University of Health Sciences, Otukpo, Benue State, Nigeria · College of Medicine · Faculty of Basic Medical Science · Department of Physiology',
    'FUHSO-PHYS-INC-2026-01-26-U23-PHS201',
    'Source file: U23 PHYS 201 1st Semester, Jan-2026 (1).jpg. One-page Introduction to Physiology (PHS 201) Continuous Assessment dated 26 January 2026. The page instructs candidates to answer all questions in the section. Two numbered essay questions are visible, with seven lettered subparts. Question 1 covers homeostasis and feedback, apoptosis and necrosis, and cell organelles. Question 2 covers muscle contraction/sliding filament theory, graded versus action potentials, the neuromuscular junction, and the all-or-none law. Marks are transcribed as printed. No duration or academic session is printed on the visible page; 2025/2026 is inferred from the January 2026 sitting date and recorded as administrative metadata.',
    'pending','all_authenticated','draft'
  )
  returning id
),
payload as (
  select * from jsonb_to_recordset($items$
  [
    {"n":1,"label":"Question 1","prompt":"(A) What do you understand by homeostasis? Write short notes on positive and negative feedback mechanisms. (10 marks)\n(B) In a tabular form, differentiate between apoptosis and necrosis. (7.5 marks)\n(C) What are cell organelles, and list five cell organelles. (7.5 marks)","topic":"pg-homeostasis"},
    {"n":2,"label":"Question 2","prompt":"(A) Describe in detail muscle contraction and the sliding filament theory. (10 marks)\n(B) Differentiate between graded membrane potential and action potential. (4 marks)\n(C) List parts of the neuromuscular junction. (6 marks)\n(D) What is the all-or-none law? (5 marks)","topic":"phys-muscle"}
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
    {"question":1,"n":1,"label":"(A)","body":"What do you understand by homeostasis? Write short notes on positive and negative feedback mechanisms. (10 marks)"},
    {"question":1,"n":2,"label":"(B)","body":"In a tabular form, differentiate between apoptosis and necrosis. (7.5 marks)"},
    {"question":1,"n":3,"label":"(C)","body":"What are cell organelles, and list five cell organelles. (7.5 marks)"},
    {"question":2,"n":1,"label":"(A)","body":"Describe in detail muscle contraction and the sliding filament theory. (10 marks)"},
    {"question":2,"n":2,"label":"(B)","body":"Differentiate between graded membrane potential and action potential. (4 marks)"},
    {"question":2,"n":3,"label":"(C)","body":"List parts of the neuromuscular junction. (6 marks)"},
    {"question":2,"n":4,"label":"(D)","body":"What is the all-or-none law? (5 marks)"}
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
  where source_reference='FUHSO-PHYS-INC-2026-01-26-U23-PHS201'
    and collection_type='incourse' and status='draft' and rights_status='pending';
  select count(*) into q from public.library_items i
  join public.library_collections lc on lc.id=i.collection_id
  where lc.source_reference='FUHSO-PHYS-INC-2026-01-26-U23-PHS201'
    and i.status='draft';
  select count(*) into p from public.library_item_parts ip
  join public.library_items i on i.id=ip.item_id
  join public.library_collections lc on lc.id=i.collection_id
  where lc.source_reference='FUHSO-PHYS-INC-2026-01-26-U23-PHS201'
    and ip.status='draft';
  if c<>1 then raise exception 'Expected 1 draft PHS201 collection; found %.',c; end if;
  if q<>2 then raise exception 'Expected 2 source questions; found %.',q; end if;
  if p<>7 then raise exception 'Expected 7 source subparts; found %.',p; end if;
end $$;

commit;

select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,
       count(distinct i.id) as source_questions,
       count(distinct ip.id) as source_subparts
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2026-01-26-U23-PHS201'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;

select i.sort_order,i.source_item_label,count(ip.id) as source_subparts
from public.library_collections c
join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2026-01-26-U23-PHS201'
group by i.id,i.sort_order,i.source_item_label
order by i.sort_order;
