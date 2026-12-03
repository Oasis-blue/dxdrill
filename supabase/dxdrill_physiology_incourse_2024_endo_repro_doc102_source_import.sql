-- FUHSO U21 Physiology in-course source import · DOC-102
-- Endo-Reproductive Physiology (PHS 301), End-of-Course Assessment, 4 October 2024.
-- Source-faithful transcription from the supplied one-page scan.
-- Source-only ingestion: no proposed answers, rubrics, MCQs, or T/F derivatives here.
-- Rights remain pending; all records remain draft.
begin;

do $$
begin
  if exists (
    select 1 from public.library_collections
    where source_reference = 'FUHSO-PHYS-INC-2024-10-04-U21-DOC-102'
  ) then
    raise exception 'DOC-102 already imported; inspect the existing collection. No changes made.';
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
    'FUHSO Physiology End-of-Course Assessment · Endo-Reproductive Physiology · 2024-10-04',
    'U21','2024/2025','Endo-Reproductive Physiology · End-of-Course Assessment','2024-10-04',
    'physiology',
    'Federal University of Health Sciences, Otukpo, Benue State, Nigeria · Faculty of Basic Medical Sciences · Department of Human Physiology',
    'FUHSO-PHYS-INC-2024-10-04-U21-DOC-102',
    'Source file: U21 PHYS 301 (Endo-Repro) 2nd Semester, Oct-2024 (1).pdf. One-page Endo-Reproductive Physiology (PHS 301) End-of-Course Assessment dated 4 October 2024; 300L MBBS; 2024/2025 session; duration 1½ hours; instruction: Answer ALL questions. Four numbered questions are visible. No marks are printed beside the questions on the supplied page. Preserve the wording “anterior and pituitary hormones” in Question 3 as printed; it may be an omission/typographical error for “anterior and posterior pituitary hormones”, but this import does not silently correct the source. Source-only ingestion; no answer key implied.',
    'pending','all_authenticated','draft'
  )
  returning id
),
payload as (
  select * from jsonb_to_recordset($items$
  [
    {"n":1,"label":"Question 1","prompt":"(a) What is puberty?\n(b) Briefly, give details of physiology of puberty.\n(c) Explain the role of gene and hormones in puberty.","topic":"npc-puberty"},
    {"n":2,"label":"Question 2","prompt":"Reproductive system objectively seek to unite male and female gametes. Describe how this occurs in man.\nExplain why the fetus, as a graft, is not destroyed by the mother.","topic":"npc-reproductive-physiology"},
    {"n":3,"label":"Question 3","prompt":"Draw the schema of the hypothalamo-pituitary system.\nBriefly explain the physiologic function(s) of the Anterior and pituitary hormones you Know.","topic":"npc-hypothalamic-pituitary"},
    {"n":4,"label":"Question 4","prompt":"Write short notes on the following: (i) Syndrome of inappropriate antidiuretic hormone secretion (ii) Gigantism (iii) Congenital adrenal hyperplasia.","topic":"npc-endocrine-disorders"}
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
    {"question":1,"n":1,"label":"(a)","body":"What is puberty?"},
    {"question":1,"n":2,"label":"(b)","body":"Briefly, give details of physiology of puberty."},
    {"question":1,"n":3,"label":"(c)","body":"Explain the role of gene and hormones in puberty."},
    {"question":2,"n":1,"label":"Prompt 1","body":"Reproductive system objectively seek to unite male and female gametes. Describe how this occurs in man."},
    {"question":2,"n":2,"label":"Prompt 2","body":"Explain why the fetus, as a graft, is not destroyed by the mother."},
    {"question":3,"n":1,"label":"Instruction 1","body":"Draw the schema of the hypothalamo-pituitary system."},
    {"question":3,"n":2,"label":"Instruction 2","body":"Briefly explain the physiologic function(s) of the Anterior and pituitary hormones you Know."},
    {"question":4,"n":1,"label":"(i)","body":"Syndrome of inappropriate antidiuretic hormone secretion"},
    {"question":4,"n":2,"label":"(ii)","body":"Gigantism"},
    {"question":4,"n":3,"label":"(iii)","body":"Congenital adrenal hyperplasia"}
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
  where source_reference='FUHSO-PHYS-INC-2024-10-04-U21-DOC-102'
    and collection_type='incourse' and status='draft' and rights_status='pending';
  select count(*) into q from public.library_items i
  join public.library_collections lc on lc.id=i.collection_id
  where lc.source_reference='FUHSO-PHYS-INC-2024-10-04-U21-DOC-102'
    and i.status='draft';
  select count(*) into p from public.library_item_parts ip
  join public.library_items i on i.id=ip.item_id
  join public.library_collections lc on lc.id=i.collection_id
  where lc.source_reference='FUHSO-PHYS-INC-2024-10-04-U21-DOC-102'
    and ip.status='draft';
  if c<>1 then raise exception 'Expected 1 draft DOC-102 collection; found %.',c; end if;
  if q<>4 then raise exception 'Expected 4 source questions; found %.',q; end if;
  if p<>10 then raise exception 'Expected 10 source subparts; found %.',p; end if;
end $$;

commit;

select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,
       count(distinct i.id) as source_questions,
       count(distinct ip.id) as source_subparts
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-10-04-U21-DOC-102'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;
