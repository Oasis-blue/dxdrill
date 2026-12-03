-- FUHSO U20 Physiology · Special Senses · Essay Section
-- Source-faithful transcription from the supplied photograph.
-- Source-only import: no proposed answers, rubrics, MCQs or T/F derivatives here.
-- The source page shows no date, course code, academic session or sitting identifier.
-- Rights remain pending; collection and items remain draft.
begin;

do $$
begin
 if exists(select 1 from public.library_collections where source_reference='FUHSO-PHYS-INC-U20-SPECIAL-SENSES')
 then raise exception 'U20 Special Senses paper already imported; inspect existing collection. No changes made.'; end if;
end $$;

with new_collection as (
 insert into public.library_collections(
  collection_type,title,cohort_label,academic_year,session_label,sitting_date,
  subject_id,source_attribution,source_reference,provenance_notes,
  rights_status,audience_scope,status
 )
 values(
  'incourse',
  'FUHSO U20 Physiology · Special Senses · Essay Section',
  'U20',null,'Essay Section',null,
  'physiology',
  'Federal University of Health Sciences, Otukpo, Nigeria · Department of Physiology (institutional attribution from supplied project source context)',
  'FUHSO-PHYS-INC-U20-SPECIAL-SENSES',
  'Source file: U20 PHYS Special Senses Physiology (1).jpeg. The supplied page is headed “ESSAY SECTION”, instructs candidates to attempt all questions and gives a time allowed of 40 minutes. Two questions are visible. No date, course code or academic session is printed on this page; these fields are intentionally not inferred. Question 1 asks for an essay on intraocular fluid covering definition, types, functions, formation, drainage and applied physiology. Question 2 asks for a short note on auditory transduction in relation to the organ of Corti. The wording “in relation to organ or corti” is transcribed with only spacing/capitalisation normalised in the stored prompt.',
  'pending','all_authenticated','draft'
 )
 returning id
),
payload as (
 select * from jsonb_to_recordset($items$
 [
  {"n":1,"label":"Question 1","prompt":"Write an essay on intraocular fluid: definition, types, functions, formation, drainage and applied physiology.","topic":"pl-special-senses"},
  {"n":2,"label":"Question 2","prompt":"Write a short note on auditory transduction in relation to the organ of Corti.","topic":"pl-special-senses"}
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
  {"question":1,"n":1,"label":"Definition","body":"Define intraocular fluid."},
  {"question":1,"n":2,"label":"Types","body":"State the types of intraocular fluid."},
  {"question":1,"n":3,"label":"Functions","body":"Describe the functions of intraocular fluid."},
  {"question":1,"n":4,"label":"Formation","body":"Describe the formation of intraocular fluid."},
  {"question":1,"n":5,"label":"Drainage","body":"Describe the drainage of intraocular fluid."},
  {"question":1,"n":6,"label":"Applied physiology","body":"Discuss the applied physiology of intraocular fluid."},
  {"question":2,"n":1,"label":"Auditory transduction","body":"Write a short note on auditory transduction in relation to the organ of Corti."}
 ]$parts$::jsonb) as p(question integer,n integer,label text,body text)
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
 select count(*) into c from public.library_collections where source_reference='FUHSO-PHYS-INC-U20-SPECIAL-SENSES' and collection_type='incourse' and status='draft' and rights_status='pending';
 select count(*) into q from public.library_items i join public.library_collections lc on lc.id=i.collection_id where lc.source_reference='FUHSO-PHYS-INC-U20-SPECIAL-SENSES' and i.status='draft';
 select count(*) into p from public.library_item_parts ip join public.library_items i on i.id=ip.item_id join public.library_collections lc on lc.id=i.collection_id where lc.source_reference='FUHSO-PHYS-INC-U20-SPECIAL-SENSES' and ip.status='draft';
 if c<>1 then raise exception 'Expected 1 draft Special Senses collection; found %.',c; end if;
 if q<>2 then raise exception 'Expected 2 source questions; found %.',q; end if;
 if p<>7 then raise exception 'Expected 7 source subparts; found %.',p; end if;
end $$;

commit;

select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,
 count(distinct i.id) as source_questions,count(distinct ip.id) as source_subparts
from public.library_collections c left join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-U20-SPECIAL-SENSES'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;

select i.sort_order,i.source_item_label,count(ip.id) as source_subparts
from public.library_collections c join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-U20-SPECIAL-SENSES'
group by i.id,i.sort_order,i.source_item_label order by i.sort_order;
