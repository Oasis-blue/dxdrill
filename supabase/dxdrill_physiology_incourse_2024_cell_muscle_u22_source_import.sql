-- FUHSO U22 Physiology · Cell & Muscle source import
-- Source file: U22 PHYS (Cell & Muscle) 1st Semester, 08-10-24 (1).jpeg
-- The supplied image contains the question page only; sitting metadata below is taken from the filename.
-- Source-only ingestion: no proposed answers, rubrics, MCQs or T/F derivatives here.
-- Rights pending; records remain draft.
begin;

do $$
begin
 if exists(select 1 from public.library_collections where source_reference='FUHSO-PHYS-INC-2024-10-08-U22-CELL-MUSCLE')
 then raise exception 'U22 Cell & Muscle source already imported; inspect existing collection. No changes made.'; end if;
end $$;

with new_collection as (
 insert into public.library_collections(
  collection_type,title,cohort_label,academic_year,session_label,sitting_date,
  subject_id,source_attribution,source_reference,provenance_notes,
  rights_status,audience_scope,status
 )
 values(
  'incourse','FUHSO Physiology · Cell & Muscle · 2024-10-08',
  'U22','2024/2025','Physiology · Cell & Muscle · 1st Semester','2024-10-08',
  'physiology',
  'Federal University of Health Sciences, Otukpo, Benue State, Nigeria · Department of Physiology',
  'FUHSO-PHYS-INC-2024-10-08-U22-CELL-MUSCLE',
  'Source file: U22 PHYS (Cell & Muscle) 1st Semester, 08-10-24 (1).jpeg. The supplied image is a single handwritten question page. The date and U22 cohort are taken from the filename; the image itself does not show the examination header, duration or instructions. Five numbered questions are visible. Question 1 includes three listed concepts; Question 5 includes two subparts. Wording is transcribed from the image; “Hypo Atrophy” is retained as written rather than silently normalized.',
  'pending','all_authenticated','draft'
 ) returning id
),
payload as (
 select * from jsonb_to_recordset($items$
[
 {"n":1,"label":"Question 1","prompt":"Using suitable examples, write an essay on the following: (a) Hypertrophy (b) Hyperplasia (c) Hypo Atrophy."},
 {"n":2,"label":"Question 2","prompt":"Discuss briefly 4 (four) medical applications of biotechnology."},
 {"n":3,"label":"Question 3","prompt":"Explain the ionic basis of resting membrane potential."},
 {"n":4,"label":"Question 4","prompt":"Using a tabular format, outline the actions of the parasympathetic and sympathetic divisions of the autonomic nervous system on 10 organs of the body."},
 {"n":5,"label":"Question 5","prompt":"The cell membrane is an organelle of the cell with active biological functions. (i) List 5 of these functions. (ii) Discuss the role of the cell membrane in transmembrane transport."}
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
 {"question":1,"n":1,"label":"(a)","body":"Hypertrophy"},
 {"question":1,"n":2,"label":"(b)","body":"Hyperplasia"},
 {"question":1,"n":3,"label":"(c)","body":"Hypo Atrophy"},
 {"question":5,"n":1,"label":"(i)","body":"List 5 of these functions."},
 {"question":5,"n":2,"label":"(ii)","body":"Discuss the role of the cell membrane in transmembrane transport."}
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
 where source_reference='FUHSO-PHYS-INC-2024-10-08-U22-CELL-MUSCLE'
 and collection_type='incourse' and status='draft' and rights_status='pending';
 select count(*) into q from public.library_items i
 join public.library_collections lc on lc.id=i.collection_id
 where lc.source_reference='FUHSO-PHYS-INC-2024-10-08-U22-CELL-MUSCLE' and i.status='draft';
 select count(*) into p from public.library_item_parts ip
 join public.library_items i on i.id=ip.item_id
 join public.library_collections lc on lc.id=i.collection_id
 where lc.source_reference='FUHSO-PHYS-INC-2024-10-08-U22-CELL-MUSCLE' and ip.status='draft';
 if c<>1 then raise exception 'Expected 1 draft collection; found %.',c; end if;
 if q<>5 then raise exception 'Expected 5 source questions; found %.',q; end if;
 if p<>5 then raise exception 'Expected 5 source subparts; found %.',p; end if;
end $$;

commit;

select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,
 count(distinct i.id) as source_questions,count(distinct ip.id) as source_subparts
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-10-08-U22-CELL-MUSCLE'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;

select i.sort_order,i.source_item_label,i.prompt,count(ip.id) as subparts
from public.library_collections c
join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-10-08-U22-CELL-MUSCLE'
group by i.id,i.sort_order,i.source_item_label,i.prompt order by i.sort_order;
