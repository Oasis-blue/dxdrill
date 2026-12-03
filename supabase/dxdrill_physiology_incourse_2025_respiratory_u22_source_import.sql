-- FUHSO U22 Physiology in-course source import · Respiratory Physiology · 30 July 2025
-- Source-faithful transcription from supplied image.
-- Source-only ingestion: no answers, rubrics, MCQs, or T/F derivatives in this script.
-- Rights remain pending; collection and items remain draft.
begin;

do $$
begin
  if exists (
    select 1 from public.library_collections
    where source_reference='FUHSO-PHYS-INC-2025-07-30-U22-PHS204-RESP'
  ) then
    raise exception 'Respiratory paper already imported; inspect existing collection. No changes made.';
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
    'FUHSO PHS 204 Respiratory Physiology · End of Course Assessment · 2025-07-30',
    'U22',null,'End of Course Assessment','2025-07-30',
    'physiology',
    'Federal University of Health Sciences, Otukpo, Benue State, Nigeria · Faculty of Basic Medical Sciences · Department of Human Physiology',
    'FUHSO-PHYS-INC-2025-07-30-U22-PHS204-RESP',
    'Source file: U22 PHYS 204 2nd Semester (Respiratory), July-2025 (1).jpg. Supplied single-page image. Header identifies PHS 204: Respiratory Physiology (2 CUs), End of Course Assessment result dated 30/07/2025, time allowed 2 hours. The cohort label U22 is taken from the supplied filename, not printed in the visible paper header. Four numbered questions are visible. The final subquestion ends with “these compensatory mechanisms?” and is transcribed as visible. No marks are shown.',
    'pending','all_authenticated','draft'
  )
  returning id
),
payload as (
  select * from jsonb_to_recordset($items$
  [
    {"n":1,"label":"Question 1","prompt":"With the aid of an annotated diagram, fully describe the respiratory airway and its subdivision. Add a note of the physio-clinical importance anatomical and pathological dead spaces.","topic":"npc-respiratory-airways"},
    {"n":2,"label":"Question 2","prompt":"Explain respiratory compliance. Describe the physiology of the pleural membrane. Comment on its contribution to enhancing compliance and the clinical implication for its functional failure. Support with example.","topic":"npc-respiratory-mechanics"},
    {"n":3,"label":"Question 3","prompt":"(A) Explain concisely how oxygen is transported in the blood.\n(B) What is the physiological significance of the oxygen dissociation curve?\n(C) Compare and contrast the Haldane Effect and the Bohr Effect.","topic":"npc-gas-transport"},
    {"n":4,"label":"Question 4","prompt":"(A) What do you understand by hypoxia?\n(B) For an individual that have suddenly experienced hypoxic state, how does the cardio-respiratory regulatory centers immediately react to reverse the condition?\n(C) What are the implications of failure in these compensatory mechanisms?","topic":"npc-hypoxia"}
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
    {"question":1,"n":1,"label":"Instruction 1","body":"With the aid of an annotated diagram, fully describe the respiratory airway and its subdivision."},
    {"question":1,"n":2,"label":"Instruction 2","body":"Add a note of the physio-clinical importance anatomical and pathological dead spaces."},
    {"question":2,"n":1,"label":"Instruction 1","body":"Explain respiratory compliance."},
    {"question":2,"n":2,"label":"Instruction 2","body":"Describe the physiology of the pleural membrane."},
    {"question":2,"n":3,"label":"Instruction 3","body":"Comment on its contribution to enhancing compliance and the clinical implication for its functional failure. Support with example."},
    {"question":3,"n":1,"label":"(A)","body":"Explain concisely how oxygen is transported in the blood."},
    {"question":3,"n":2,"label":"(B)","body":"What is the physiological significance of the oxygen dissociation curve?"},
    {"question":3,"n":3,"label":"(C)","body":"Compare and contrast the Haldane Effect and the Bohr Effect."},
    {"question":4,"n":1,"label":"(A)","body":"What do you understand by hypoxia?"},
    {"question":4,"n":2,"label":"(B)","body":"For an individual that have suddenly experienced hypoxic state, how does the cardio-respiratory regulatory centers immediately react to reverse the condition?"},
    {"question":4,"n":3,"label":"(C)","body":"What are the implications of failure in these compensatory mechanisms?"}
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
  where source_reference='FUHSO-PHYS-INC-2025-07-30-U22-PHS204-RESP'
    and collection_type='incourse' and status='draft' and rights_status='pending';
  select count(*) into q from public.library_items i
  join public.library_collections lc on lc.id=i.collection_id
  where lc.source_reference='FUHSO-PHYS-INC-2025-07-30-U22-PHS204-RESP'
    and i.status='draft';
  select count(*) into p from public.library_item_parts ip
  join public.library_items i on i.id=ip.item_id
  join public.library_collections lc on lc.id=i.collection_id
  where lc.source_reference='FUHSO-PHYS-INC-2025-07-30-U22-PHS204-RESP'
    and ip.status='draft';
  if c<>1 then raise exception 'Expected 1 draft Respiratory collection; found %.',c; end if;
  if q<>4 then raise exception 'Expected 4 source questions; found %.',q; end if;
  if p<>11 then raise exception 'Expected 11 source subparts; found %.',p; end if;
end $$;

commit;

select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,
       count(distinct i.id) as source_questions,
       count(distinct ip.id) as source_subparts
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2025-07-30-U22-PHS204-RESP'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;
