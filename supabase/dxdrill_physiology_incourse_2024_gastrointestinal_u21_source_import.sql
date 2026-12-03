-- FUHSO U21 200L MBBS Continuous Assessment in Gastrointestinal System
-- Sitting date: 7 November 2024 · Source filename: U21 PHYS (GIT) 2nd Semester, Nov2024
-- The paper header states MBBS Program (2021/2022 Set), answer any four questions, duration 2 hours.
-- Source-only ingestion; rights pending and records remain draft.
begin;

do $$
begin
 if exists(select 1 from public.library_collections where source_reference='FUHSO-PHYS-INC-2024-11-07-U21-GIT')
 then raise exception 'U21 GIT CA already imported; inspect existing collection. No changes made.'; end if;
end $$;

with new_collection as (
 insert into public.library_collections(
  collection_type,title,cohort_label,academic_year,session_label,sitting_date,
  subject_id,source_attribution,source_reference,provenance_notes,
  rights_status,audience_scope,status
 )
 values(
  'incourse','FUHSO Gastrointestinal System Physiology Continuous Assessment · 2024-11-07',
  'U21','2021/2022','200L MBBS · Continuous Assessment · Gastrointestinal System','2024-11-07',
  'physiology',
  'Federal University of Health Sciences, Otukpo, Benue State, Nigeria · Department of Physiology',
  'FUHSO-PHYS-INC-2024-11-07-U21-GIT',
  'Source file: U21 PHYS (GIT) 2nd Semester, Nov2024 (1).pdf. One-page Continuous Assessment (CA) in Gastrointestinal System for 200L MBBS Program (2021/2022 Set), dated 7 November 2024. Instruction: Answer any four questions. Duration: 2 hours. Five numbered questions are visible. Question 1 has three guide headings; Question 3 asks for brief notes on three processes. A partial unrelated text fragment appears near the lower edge of the scan and is not treated as an additional question.',
  'pending','all_authenticated','draft'
 ) returning id
),
payload as (
 select * from jsonb_to_recordset($items$
[
 {"n":1,"label":"Question 1","prompt":"Write a short note on gastric secretion using the following as guides: (a) Site of secretion (b) Functions (c) Stimuli."},
 {"n":2,"label":"Question 2","prompt":"Write a short note on the fate of dietary fibers in the gut."},
 {"n":3,"label":"Question 3","prompt":"Write brief notes on the following: (a) Mastication (b) Vomiting (c) Defecation."},
 {"n":4,"label":"Question 4","prompt":"Describe the roles of liver in carbohydrate, protein and lipid metabolisms."},
 {"n":5,"label":"Question 5","prompt":"Describe the gastro-duodenal defense mechanisms that protect the gut against gastric acidity."}
]
$items$::jsonb) as p(n integer,label text,prompt text)
),
inserted as (
 insert into public.library_items(collection_id,sort_order,item_format,prompt,subject_id,topic_id,source_item_label,status)
 select c.id,p.n,'essay',p.prompt,'physiology',null,p.label,'draft'
 from new_collection c cross join payload p returning id,sort_order
),
parts_payload as (
 select * from jsonb_to_recordset($parts$
[
 {"question":1,"n":1,"label":"(a)","body":"Site of secretion."},
 {"question":1,"n":2,"label":"(b)","body":"Functions."},
 {"question":1,"n":3,"label":"(c)","body":"Stimuli."},
 {"question":3,"n":1,"label":"(a)","body":"Mastication."},
 {"question":3,"n":2,"label":"(b)","body":"Vomiting."},
 {"question":3,"n":3,"label":"(c)","body":"Defecation."}
]
$parts$::jsonb) as p(question integer,n integer,label text,body text)
),
parts as (
 insert into public.library_item_parts(item_id,sort_order,part_type,heading,body,status)
 select i.id,p.n,'prompt',p.label,p.body,'draft'
 from inserted i join parts_payload p on p.question=i.sort_order
 returning id
)
select (select count(*) from inserted) as imported_source_questions,
       (select count(*) from parts) as imported_source_subparts;

do $$
declare c integer; q integer; p integer;
begin
 select count(*) into c from public.library_collections
 where source_reference='FUHSO-PHYS-INC-2024-11-07-U21-GIT'
 and collection_type='incourse' and status='draft' and rights_status='pending';
 select count(*) into q from public.library_items i
 join public.library_collections lc on lc.id=i.collection_id
 where lc.source_reference='FUHSO-PHYS-INC-2024-11-07-U21-GIT' and i.status='draft';
 select count(*) into p from public.library_item_parts ip
 join public.library_items i on i.id=ip.item_id
 join public.library_collections lc on lc.id=i.collection_id
 where lc.source_reference='FUHSO-PHYS-INC-2024-11-07-U21-GIT' and ip.status='draft';
 if c<>1 then raise exception 'Expected 1 draft collection; found %.',c; end if;
 if q<>5 then raise exception 'Expected 5 source questions; found %.',q; end if;
 if p<>6 then raise exception 'Expected 6 source subparts; found %.',p; end if;
end $$;

commit;

select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,
 count(distinct i.id) as source_questions,count(distinct ip.id) as source_subparts
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-11-07-U21-GIT'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;

select i.sort_order,i.source_item_label,i.prompt,count(ip.id) as subparts
from public.library_collections c
join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-11-07-U21-GIT'
group by i.id,i.sort_order,i.source_item_label,i.prompt order by i.sort_order;
