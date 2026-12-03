-- FUHSO U21 300L MBBS End-of-Course Assessment · Special Senses & Environmental Physiology
-- Sitting date: 7 August 2025 · Academic session: 2024/2025
-- Source: U21 PHYS 3rd Semester (Special Senses & Environ), August-2025 (1).pdf
-- Source-only ingestion; rights pending and all records remain draft.
begin;

do $$
begin
 if exists(select 1 from public.library_collections where source_reference='FUHSO-PHYS-EOC-2025-08-07-U21-SPECIAL-SENSES-ENV')
 then raise exception 'U21 Special Senses & Environmental Physiology assessment already imported; inspect existing collection. No changes made.'; end if;
end $$;

with new_collection as (
 insert into public.library_collections(
  collection_type,title,cohort_label,academic_year,session_label,sitting_date,
  subject_id,source_attribution,source_reference,provenance_notes,
  rights_status,audience_scope,status
 )
 values(
  'incourse','FUHSO Special Senses & Environmental Physiology End-of-Course Assessment · 2025-08-07',
  'U21','2024/2025','300L MBBS · End-of-Course Assessment · 3rd Semester','2025-08-07',
  'physiology',
  'Federal University of Health Sciences, Otukpo, Benue State, Nigeria · Faculty of Basic Medical Sciences · Department of Physiology',
  'FUHSO-PHYS-EOC-2025-08-07-U21-SPECIAL-SENSES-ENV',
  'Source file: U21 PHYS 3rd Semester (Special Senses & Environ), August-2025 (1).pdf. Header: End of Course Assessments for 2024/2025 session for 300L MBBS; Special Senses & Environmental Physiology; date 7th August 2025; time allowed 2 hours; answer all questions. Five numbered questions are visible. Question 3 contains five short-note topics; Question 5 contains three short-note topics. Preserve source wording, including "Weightlessness".',
  'pending','all_authenticated','draft'
 ) returning id
),
payload as (
 select * from jsonb_to_recordset($items$
[
 {"n":1,"label":"Question 1","prompt":"Write a note on the ocular movements specifying the muscles involved and types of movements."},
 {"n":2,"label":"Question 2","prompt":"Write briefly on refractory errors specifying the underlying causes and corrections."},
 {"n":3,"label":"Question 3","prompt":"Write short notes on the following: (a) Olfactory Receptor Neurons (b) Taste Buds (c) Vertigo (d) Tympanic Reflex (e) Conductive Hearing Loss."},
 {"n":4,"label":"Question 4","prompt":"Briefly discuss high altitude acclimatization."},
 {"n":5,"label":"Question 5","prompt":"Write short notes on the following: (a) Hyperthermia (b) Nitrogen Narcosis (c) Weightlessness."}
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
 {"question":3,"n":1,"label":"(a)","body":"Olfactory Receptor Neurons."},
 {"question":3,"n":2,"label":"(b)","body":"Taste Buds."},
 {"question":3,"n":3,"label":"(c)","body":"Vertigo."},
 {"question":3,"n":4,"label":"(d)","body":"Tympanic Reflex."},
 {"question":3,"n":5,"label":"(e)","body":"Conductive Hearing Loss."},
 {"question":5,"n":1,"label":"(a)","body":"Hyperthermia."},
 {"question":5,"n":2,"label":"(b)","body":"Nitrogen Narcosis."},
 {"question":5,"n":3,"label":"(c)","body":"Weightlessness."}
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
 where source_reference='FUHSO-PHYS-EOC-2025-08-07-U21-SPECIAL-SENSES-ENV'
 and collection_type='incourse' and status='draft' and rights_status='pending';
 select count(*) into q from public.library_items i
 join public.library_collections lc on lc.id=i.collection_id
 where lc.source_reference='FUHSO-PHYS-EOC-2025-08-07-U21-SPECIAL-SENSES-ENV' and i.status='draft';
 select count(*) into p from public.library_item_parts ip
 join public.library_items i on i.id=ip.item_id
 join public.library_collections lc on lc.id=i.collection_id
 where lc.source_reference='FUHSO-PHYS-EOC-2025-08-07-U21-SPECIAL-SENSES-ENV' and ip.status='draft';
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
where c.source_reference='FUHSO-PHYS-EOC-2025-08-07-U21-SPECIAL-SENSES-ENV'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;

select i.sort_order,i.source_item_label,i.prompt,count(ip.id) as subparts
from public.library_collections c
join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-EOC-2025-08-07-U21-SPECIAL-SENSES-ENV'
group by i.id,i.sort_order,i.source_item_label,i.prompt order by i.sort_order;
