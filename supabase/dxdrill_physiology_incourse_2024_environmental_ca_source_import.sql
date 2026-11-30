-- FUHSO Physiology in-course source import
-- Environmental Physiology Continuous Assessment, 21 May 2024.
-- One-page partial source: five visible essay prompts only; do not imply the full paper is present.
-- Source-faithful reconstruction from the original scan and reconciliation checkpoint.
-- Printed header level prefix is obscured; course code is preserved as PIO 303.
-- Parenthetical values (4),(5),(6),(4),(5) are preserved as printed, likely marks but unconfirmed.
-- Handwritten margin numerals are excluded from source question numbering.
-- Rights remain pending. All records remain draft.
begin;

do $$
begin
  if exists (
    select 1 from public.library_collections
    where source_reference = 'FUHSO-PHYS-INC-2024-05-21-U20-ENV'
  ) then
    raise exception 'Environmental Physiology CA source already imported; inspect existing collection. No changes made.';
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
    'FUHSO Physiology Continuous Assessment · Environmental Physiology · 2024-05-21',
    'U20','2023/2024','Environmental Physiology · Continuous Assessment','2024-05-21',
    'physiology',
    'Federal University of Health Sciences, Otukpo, Benue State, Nigeria · Department of Physiology',
    'FUHSO-PHYS-INC-2024-05-21-U20-ENV',
    'Source file: U20 PHYS 303 Environmental physiology-1.pdf (one supplied page only). Printed heading is partially obscured by the logo; visible text ends “L MBBS CONTINUOUS ASSESSMENT (CA) IN ENVIRONMENTAL PHYSIOLOGY”; do not infer the missing level prefix. Course code is preserved as printed: PIO 303. Academic session 2023/2024; date 21 May 2024; duration 1 hour 30 minutes; instruction: Answer any four questions. Five essay prompts are visible on the supplied page; the source does not establish that this is the complete paper. Parenthetical values (4), (5), (6), (4), (5) are retained in source_item_label as printed values, likely marks but not confirmed. Handwritten left-margin numerals are annotations and are not treated as printed question numbers. Preserve heat subpart labels d/e/f and the repeated b/b/c labels under weightlessness. The separate ii prompt on 6G is preserved as a separate part. Source-only ingestion; no answer key implied.',
    'pending','all_authenticated','draft'
  )
  returning id
),
payload as (
  select * from jsonb_to_recordset($items$
  [
    {"n":1,"label":"Visible essay prompt 1 · printed (4), likely marks","prompt":"Write an essay on high altitude acclimatization. Add notes on various adaptive changes exhibited by mountain dwellers."},
    {"n":2,"label":"Visible essay prompt 2 · printed (5), likely marks","prompt":"Climate change is a global phenomenon. Nigeria, the most populous black Country has been faced with long episodes of heat over the months;"},
    {"n":3,"label":"Visible essay prompt 3 · printed (6), likely marks","prompt":"Using the following as basic guides, write a note on weightlessness."},
    {"n":4,"label":"Visible essay prompt 4 · printed (4), likely marks","prompt":"Write an essay on the deep sea physiology with emphasis on nitrogen narcosis."},
    {"n":5,"label":"Visible essay prompt 5 · printed (5), likely marks","prompt":"Enumerate the various health risks posed by indiscriminate exposure to ambient light."}
  ]$items$::jsonb) as p(n integer,label text,prompt text)
),
inserted as (
  insert into public.library_items(collection_id,sort_order,item_format,prompt,subject_id,source_item_label,status)
  select c.id,p.n,'essay',p.prompt,'physiology',p.label,'draft'
  from new_collection c cross join payload p
  returning id,sort_order
),
parts_payload as (
  select * from jsonb_to_recordset($parts$
  [
    {"question":2,"n":1,"label":"d","body":"How is heat regulated?"},
    {"question":2,"n":2,"label":"e","body":"Write a note on heat acclimatization."},
    {"question":2,"n":3,"label":"f","body":"Discuss the implications of non-acclimatization to heat."},
    {"question":3,"n":1,"label":"i","body":"(b) Causes (b) Physiologic events (c) Prevention."},
    {"question":3,"n":2,"label":"ii","body":"Discuss the circulatory effects of high gravitational force equivalent (6G)."}
  ]$parts$::jsonb) as p(question integer,n integer,label text,body text)
),
parts as (
  insert into public.library_item_parts(item_id,sort_order,part_type,heading,body,status)
  select i.id,p.n,'prompt',p.label,p.body,'draft'
  from inserted i join parts_payload p on p.question=i.sort_order
  returning id
)
select (select count(*) from inserted) as imported_questions,
       (select count(*) from parts) as imported_subparts;

do $$
declare c integer; q integer; p integer;
begin
  select count(*) into c from public.library_collections
  where source_reference='FUHSO-PHYS-INC-2024-05-21-U20-ENV'
    and collection_type='incourse' and status='draft' and rights_status='pending';
  select count(*) into q from public.library_items i
  join public.library_collections lc on lc.id=i.collection_id
  where lc.source_reference='FUHSO-PHYS-INC-2024-05-21-U20-ENV' and i.status='draft';
  select count(*) into p from public.library_item_parts ip
  join public.library_items i on i.id=ip.item_id
  join public.library_collections lc on lc.id=i.collection_id
  where lc.source_reference='FUHSO-PHYS-INC-2024-05-21-U20-ENV';
  if c<>1 then raise exception 'Expected 1 draft collection; found %.',c; end if;
  if q<>5 then raise exception 'Expected 5 visible source prompts; found %.',q; end if;
  if p<>5 then raise exception 'Expected 5 source subparts; found %.',p; end if;
end $$;

commit;

select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,
       count(distinct i.id) as visible_source_questions,
       count(distinct ip.id) as source_subparts
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-05-21-U20-ENV'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;
