-- FUHSO U21 Physiology · First Semester Combined Assessment · 2024
-- Source: U21 PHYS 1st Semester Combined, 2024 (1).pdf
-- The supplied page is headed "ESSAY SECTION"; time allowed 80 minutes; answer four questions only.
-- No exact sitting date or academic session is printed on this page; do not infer one.
-- Source-only ingestion; rights pending and all records remain draft.
begin;

do $$
begin
 if exists(select 1 from public.library_collections where source_reference='FUHSO-PHYS-INC-2024-U21-1ST-SEM-COMBINED')
 then raise exception 'U21 First Semester Combined source already imported; inspect existing collection. No changes made.'; end if;
end $$;

with new_collection as (
 insert into public.library_collections(
  collection_type,title,cohort_label,academic_year,session_label,sitting_date,
  subject_id,source_attribution,source_reference,provenance_notes,
  rights_status,audience_scope,status
 )
 values(
  'incourse','FUHSO Physiology · First Semester Combined Essay Assessment · 2024',
  'U21',null,'First Semester · Combined Physiology · Essay Section',null,
  'physiology',
  'Federal University of Health Sciences, Otukpo, Benue State, Nigeria',
  'FUHSO-PHYS-INC-2024-U21-1ST-SEM-COMBINED',
  'Source file: U21 PHYS 1st Semester Combined, 2024 (1).pdf. The supplied one-page essay section states time allowed: 80 minutes and instruction: answer four (4) questions only in the answer booklet provided. Six numbered questions are visible. No exact sitting date, academic session or cohort label is printed on this page; U21 is taken from the source filename. Question 3 lists three homeostatic mechanisms; Question 4 has two subparts; Question 6 has two short-note topics.',
  'pending','all_authenticated','draft'
 ) returning id
),
payload as (
 select * from jsonb_to_recordset($items$
[
 {"n":1,"label":"Question 1","prompt":"Hypertension is a disease of clinical importance. Discuss the pathophysiology of the disease."},
 {"n":2,"label":"Question 2","prompt":"Using a tabular form, outline one action each of the parasympathetic and sympathetic innervations of: Eye, lacrimal glands, salivary glands, gastro-intestinal tract, gallbladder, urinary bladder, sweat glands, heart, blood vessels and bronchioles."},
 {"n":3,"label":"Question 3","prompt":"With relevant examples, explain why the following are described as homeostatic mechanisms: (i) Feed forward mechanisms (ii) Negative feedback mechanisms (iii) Positive feedback mechanisms."},
 {"n":4,"label":"Question 4","prompt":"(i) Write a short note on neuromuscular transmission. (ii) List four neuromuscular junction diseases and write a brief note on two."},
 {"n":5,"label":"Question 5","prompt":"Write an essay on adaptive immune system."},
 {"n":6,"label":"Question 6","prompt":"Write short notes on the following: (i) Properties of blood (ii) Reticuloendothelial system."}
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
 {"question":3,"n":1,"label":"(i)","body":"Feed forward mechanisms."},
 {"question":3,"n":2,"label":"(ii)","body":"Negative feedback mechanisms."},
 {"question":3,"n":3,"label":"(iii)","body":"Positive feedback mechanisms."},
 {"question":4,"n":1,"label":"(i)","body":"Write a short note on neuromuscular transmission."},
 {"question":4,"n":2,"label":"(ii)","body":"List four neuromuscular junction diseases and write a brief note on two."},
 {"question":6,"n":1,"label":"(i)","body":"Properties of blood."},
 {"question":6,"n":2,"label":"(ii)","body":"Reticuloendothelial system."}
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
 where source_reference='FUHSO-PHYS-INC-2024-U21-1ST-SEM-COMBINED'
 and collection_type='incourse' and status='draft' and rights_status='pending';
 select count(*) into q from public.library_items i
 join public.library_collections lc on lc.id=i.collection_id
 where lc.source_reference='FUHSO-PHYS-INC-2024-U21-1ST-SEM-COMBINED' and i.status='draft';
 select count(*) into p from public.library_item_parts ip
 join public.library_items i on i.id=ip.item_id
 join public.library_collections lc on lc.id=i.collection_id
 where lc.source_reference='FUHSO-PHYS-INC-2024-U21-1ST-SEM-COMBINED' and ip.status='draft';
 if c<>1 then raise exception 'Expected 1 draft collection; found %.',c; end if;
 if q<>6 then raise exception 'Expected 6 source questions; found %.',q; end if;
 if p<>7 then raise exception 'Expected 7 source subparts; found %.',p; end if;
end $$;

commit;

select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,
 count(distinct i.id) as source_questions,count(distinct ip.id) as source_subparts
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-U21-1ST-SEM-COMBINED'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;

select i.sort_order,i.source_item_label,i.prompt,count(ip.id) as subparts
from public.library_collections c
join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-U21-1ST-SEM-COMBINED'
group by i.id,i.sort_order,i.source_item_label,i.prompt order by i.sort_order;
