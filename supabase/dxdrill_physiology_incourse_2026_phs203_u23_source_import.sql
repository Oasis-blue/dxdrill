-- FUHSO U23 PHS 203 Blood, Body Fluids and Immunity · 2025/2026 End-of-Course Assessment
-- Source-faithful transcription from the supplied one-page photograph.
-- Source-only import: no proposed answers, rubrics, MCQs or T/F derivatives here.
-- No sitting date is visible on the supplied page; sitting_date is intentionally NULL.
-- Rights remain pending; collection and items remain draft.
begin;

do $$
begin
  if exists (
    select 1 from public.library_collections
    where source_reference='FUHSO-PHYS-INC-2026-U23-PHS203'
  ) then
    raise exception 'PHS203 U23 assessment already imported; inspect existing collection. No changes made.';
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
    'FUHSO Blood, Body Fluids and Immunity (PHS 203) End-of-Course Assessment · 2025/2026',
    'U23','2025/2026','First Semester · End-of-Course Assessment',null,
    'physiology',
    'Federal University of Health Sciences, Otukpo, Nigeria · College of Medicine · Faculty of Basic Medical Sciences · Physiology Department',
    'FUHSO-PHYS-INC-2026-U23-PHS203',
    'Source file: U23 PHYS 203 1st Semester (Blood), 2026 (1).jpg. One-page Blood, Body Fluids and Immunity (PHS 203) End-of-Course Assessment for the 2025/2026 session. Duration: 1 hour 30 minutes. No exact sitting date is printed on the supplied page, so sitting_date is intentionally NULL. Three numbered questions are visible. Question 1(A) requests dehydration under five headings: definition, types, causes, signs and symptoms, and treatment; Question 1(B) asks for the fate of red blood cells; Question 1(C) asks for an essay on erythropoiesis. The five headings under Question 1(A) are retained as separate source subparts. The filename identifies this as U23; the page itself does not print a cohort code.',
    'pending','all_authenticated','draft'
  )
  returning id
),
payload as (
  select * from jsonb_to_recordset($items$
  [
    {"n":1,"label":"Question 1","prompt":"(A) Write on dehydration under the following headings: (i) Definition (10 marks); (ii) Types (10 marks); (iii) Causes (10 marks); (iv) Signs and symptoms (10 marks); (v) Treatment (10 marks).\n(B) Write a short note on the fate of red blood cells (25 marks).\n(C) Write an essay on erythropoiesis (25 marks).","topic":"pb-fluid-compartments"},
    {"n":2,"label":"Question 2","prompt":"(Source paper contains no separately numbered Question 2.)","topic":"pb-red-blood-cells"},
    {"n":3,"label":"Question 3","prompt":"(Source paper contains no separately numbered Question 3.)","topic":"pb-red-blood-cells"}
  ]$items$::jsonb) as p(n integer,label text,prompt text,topic text)
),
actual_items as (
  select * from jsonb_to_recordset($actual$
  [
    {"n":1,"label":"Question 1","prompt":"(A) Write on dehydration under the following headings: (i) Definition (10 marks); (ii) Types (10 marks); (iii) Causes (10 marks); (iv) Signs and symptoms (10 marks); (v) Treatment (10 marks).\n(B) Write a short note on the fate of red blood cells (25 marks).\n(C) Write an essay on erythropoiesis (25 marks).","topic":"pb-fluid-compartments"}
  ]$actual$::jsonb) as p(n integer,label text,prompt text,topic text)
),
inserted as (
  insert into public.library_items(collection_id,sort_order,item_format,prompt,subject_id,topic_id,source_item_label,status)
  select c.id,p.n,'essay',p.prompt,'physiology',p.topic,p.label,'draft'
  from new_collection c cross join actual_items p
  returning id,sort_order
),
parts_payload as (
  select * from jsonb_to_recordset($parts$
  [
    {"question":1,"n":1,"label":"(A)(i) Definition","body":"Write on dehydration under the heading: Definition (10 marks)."},
    {"question":1,"n":2,"label":"(A)(ii) Types","body":"Write on dehydration under the heading: Types (10 marks)."},
    {"question":1,"n":3,"label":"(A)(iii) Causes","body":"Write on dehydration under the heading: Causes (10 marks)."},
    {"question":1,"n":4,"label":"(A)(iv) Signs and symptoms","body":"Write on dehydration under the heading: Signs and symptoms (10 marks)."},
    {"question":1,"n":5,"label":"(A)(v) Treatment","body":"Write on dehydration under the heading: Treatment (10 marks)."},
    {"question":1,"n":6,"label":"(B) Fate of red blood cells","body":"Write a short note on the fate of red blood cells (25 marks)."},
    {"question":1,"n":7,"label":"(C) Erythropoiesis","body":"Write an essay on erythropoiesis (25 marks)."}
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
  where source_reference='FUHSO-PHYS-INC-2026-U23-PHS203'
    and collection_type='incourse' and status='draft' and rights_status='pending';
  select count(*) into q from public.library_items i
  join public.library_collections lc on lc.id=i.collection_id
  where lc.source_reference='FUHSO-PHYS-INC-2026-U23-PHS203' and i.status='draft';
  select count(*) into p from public.library_item_parts ip
  join public.library_items i on i.id=ip.item_id
  join public.library_collections lc on lc.id=i.collection_id
  where lc.source_reference='FUHSO-PHYS-INC-2026-U23-PHS203' and ip.status='draft';
  if c<>1 then raise exception 'Expected 1 draft PHS203 collection; found %.',c; end if;
  if q<>1 then raise exception 'Expected 1 source question block; found %.',q; end if;
  if p<>7 then raise exception 'Expected 7 source subparts; found %.',p; end if;
end $$;

commit;

select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,
       count(distinct i.id) as source_questions,
       count(distinct ip.id) as source_subparts
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2026-U23-PHS203'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;

select i.sort_order,i.source_item_label,count(ip.id) as source_subparts
from public.library_collections c
join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2026-U23-PHS203'
group by i.id,i.sort_order,i.source_item_label
order by i.sort_order;
