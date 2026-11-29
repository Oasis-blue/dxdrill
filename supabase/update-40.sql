-- DxDrill: assign primary curriculum topics to the five U20 Anatomy MB items.
-- Source: FUHSO U20 Pioneer Set, Anatomy MB Part I, 27 July 2026.
-- This corrects the original import's deliberate decision to leave topic_id unmapped.
-- Updates ONLY library_items.topic_id. Answers, rubrics, derivatives, status,
-- rights, publication state and learner question banks are untouched.
--
-- Run once in Supabase SQL Editor. The result reports each previous and new topic.
begin;

do $$
declare
  cid uuid;
  n integer;
begin
  select id into cid
  from public.library_collections
  where source_reference = 'FUHSO-ANAT-MB-2026-07-27-U20'
    and title = 'U20 Pioneer Set · Anatomy MB Part I · 27 July 2026';

  if cid is null then
    raise exception 'U20 Anatomy collection not found; no changes made.';
  end if;

  select count(*) into n
  from public.library_items
  where collection_id = cid
    and source_item_label in ('Q1','Q2','Q3','Q4','Q5');

  if n <> 5 then
    raise exception 'Expected exactly five U20 Anatomy source items; found %. No changes made.', n;
  end if;

  create temporary table anatomy_topic_mapping_before
  on commit drop as
  select source_item_label, topic_id as previous_topic_id
  from public.library_items
  where collection_id = cid
    and source_item_label in ('Q1','Q2','Q3','Q4','Q5');

  update public.library_items i
  set topic_id = m.topic_id
  from (values
    -- Appendicitis, jejunum/ileum and appendix anatomy.
    ('Q1','gr-abdomen-pelvis-and-perineum'),
    -- Predominantly skull landmarks/foramina, with IVF, genetics and midgut
    -- embryology also represented in separate subparts.
    ('Q2','gr-head-face-and-neck'),
    -- Stroke, cortical localisation and Circle of Willis are the largest
    -- integrated component; MI and connective-tissue histology are also tested.
    ('Q3','gr-neuroanatomy'),
    -- Scalp, pharyngeal apparatus and tracheoesophageal development.
    ('Q4','gr-head-face-and-neck'),
    -- Breast anatomy is the largest component; brachial plexus and clinical
    -- upper-limb anatomy are also tested. Thorax is the closest regional topic.
    ('Q5','gr-thorax')
  ) as m(source_item_label, topic_id)
  join public.library_collections c
    on c.id = cid
  where i.collection_id = c.id
    and i.source_item_label = m.source_item_label;

  get diagnostics n = row_count;
  if n <> 5 then
    raise exception 'Updated % topic mappings; expected exactly five. Transaction rolled back.', n;
  end if;
end $$;

commit;

-- Verification: previous and new topic IDs, with all five rows expected.
select i.sort_order,
       i.source_item_label,
       b.previous_topic_id,
       i.topic_id as updated_topic_id,
       case i.topic_id
         when 'gr-abdomen-pelvis-and-perineum' then 'Anatomy > Regional/gross anatomy > Abdomen, pelvis and perineum'
         when 'gr-head-face-and-neck' then 'Anatomy > Regional/gross anatomy > Head, face and neck'
         when 'gr-neuroanatomy' then 'Anatomy > Regional/gross anatomy > Neuroanatomy'
         when 'gr-thorax' then 'Anatomy > Regional/gross anatomy > Thorax'
       end as topic_name,
       i.status
from public.library_items i
join public.library_collections c on c.id = i.collection_id
left join anatomy_topic_mapping_before b
  on b.source_item_label = i.source_item_label
where c.source_reference = 'FUHSO-ANAT-MB-2026-07-27-U20'
  and i.source_item_label in ('Q1','Q2','Q3','Q4','Q5')
order by i.sort_order;
