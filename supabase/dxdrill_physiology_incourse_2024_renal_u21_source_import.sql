-- FUHSO U21 200L MBBS Continuous Assessment · Renal Physiology, Skin and Temperature Regulation (PHS 202)
-- Sitting date: 20 August 2024 · Academic session: 2024/2025
-- Source-only ingestion; rights pending and all records remain draft.
begin;

do $$
begin
 if exists(select 1 from public.library_collections where source_reference='FUHSO-PHYS-INC-2024-08-20-U21-PHS202-RENAL')
 then raise exception 'U21 PHS 202 Renal CA already imported; inspect existing collection. No changes made.'; end if;
end $$;

with new_collection as (
 insert into public.library_collections(
  collection_type,title,cohort_label,academic_year,session_label,sitting_date,
  subject_id,source_attribution,source_reference,provenance_notes,
  rights_status,audience_scope,status
 )
 values(
  'incourse','FUHSO Renal Physiology, Skin and Temperature Regulation Continuous Assessment · 2024-08-20',
  'U21','2024/2025','200L MBBS · Continuous Assessment · PHS 202 · 2nd Semester',
  '2024-08-20','physiology',
  'Federal University of Health Sciences, Otukpo, Benue State, Nigeria · Department of Physiology',
  'FUHSO-PHYS-INC-2024-08-20-U21-PHS202-RENAL',
  'Source file: U21 PHYS 202 (Renal) 2nd Semester, August-2024 (1).pdf. One-page 200L A MBBS Continuous Assessment in Renal Physiology, Skin and Temperature Regulation (PHS 202), 2024/2025 academic session, dated 20th August 2024. Instructions: answer number one and any other three. Duration: 1 hour 30 minutes. Five numbered questions are visible. Questions 1–4 each contain parts A and B; Question 5 is a single prompt. Preserve the original wording and numbering.',
  'pending','all_authenticated','draft'
 ) returning id
),
payload as (
 select * from jsonb_to_recordset($items$
[
 {"n":1,"label":"Question 1","prompt":"(A) Write a short note on the regulation of body temperature. (B) Write a short note on abnormal body temperature."},
 {"n":2,"label":"Question 2","prompt":"(A) Write a short note on functions of the kidney. (B) Write a short note on physiology of edema formation."},
 {"n":3,"label":"Question 3","prompt":"(A) Write an essay on Autoregulation of renal blood flow. (B) List ten factors regulating (affecting) Glomerular filtration rate."},
 {"n":4,"label":"Question 4","prompt":"(A) Write an essay of the role of urea and Antidiuretic hormone in the concentration of urine. (B) Write a short note on Counter current exchanger."},
 {"n":5,"label":"Question 5","prompt":"Write a note on the physiology of dialysis and artificial kidneys."}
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
 {"question":1,"n":1,"label":"(A)","body":"Write a short note on the regulation of body temperature."},
 {"question":1,"n":2,"label":"(B)","body":"Write a short note on abnormal body temperature."},
 {"question":2,"n":1,"label":"(A)","body":"Write a short note on functions of the kidney."},
 {"question":2,"n":2,"label":"(B)","body":"Write a short note on physiology of edema formation."},
 {"question":3,"n":1,"label":"(A)","body":"Write an essay on Autoregulation of renal blood flow."},
 {"question":3,"n":2,"label":"(B)","body":"List ten factors regulating (affecting) Glomerular filtration rate."},
 {"question":4,"n":1,"label":"(A)","body":"Write an essay of the role of urea and Antidiuretic hormone in the concentration of urine."},
 {"question":4,"n":2,"label":"(B)","body":"Write a short note on Counter current exchanger."}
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
 where source_reference='FUHSO-PHYS-INC-2024-08-20-U21-PHS202-RENAL'
 and collection_type='incourse' and status='draft' and rights_status='pending';
 select count(*) into q from public.library_items i
 join public.library_collections lc on lc.id=i.collection_id
 where lc.source_reference='FUHSO-PHYS-INC-2024-08-20-U21-PHS202-RENAL' and i.status='draft';
 select count(*) into p from public.library_item_parts ip
 join public.library_items i on i.id=ip.item_id
 join public.library_collections lc on lc.id=i.collection_id
 where lc.source_reference='FUHSO-PHYS-INC-2024-08-20-U21-PHS202-RENAL' and ip.status='draft';
 if c<>1 then raise exception 'Expected 1 draft collection; found %.',c; end if;
 if q<>5 then raise exception 'Expected 5 source questions; found %.',q; end if;
 if p<>8 then raise exception 'Expected 8 source subparts; found %.',p; end if;
end $$;

commit;

select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,
 count(distinct i.id) as source_questions,count(distinct ip.id) as source_subparts
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-08-20-U21-PHS202-RENAL'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;

select i.sort_order,i.source_item_label,i.prompt,count(ip.id) as subparts
from public.library_collections c
join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-08-20-U21-PHS202-RENAL'
group by i.id,i.sort_order,i.source_item_label,i.prompt order by i.sort_order;
