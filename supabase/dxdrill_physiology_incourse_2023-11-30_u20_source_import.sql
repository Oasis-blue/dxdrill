-- FUHSO U20 Physiology End-of-Course Assessment · 30 November 2023
-- Source-faithful transcription from supplied one-page scan.
-- 15 short-answer questions. No marks per question are printed on this page.
-- Source-only import; enrichment is maintained in a separate script.
-- Rights pending; collection and items remain draft.
begin;
do $$
begin
 if exists(select 1 from public.library_collections where source_reference='FUHSO-PHYS-INC-2023-11-30-U20')
 then raise exception 'U20 Physiology 30 November 2023 paper already imported; inspect existing collection. No changes made.'; end if;
end $$;
with new_collection as (
 insert into public.library_collections(
  collection_type,title,cohort_label,academic_year,session_label,sitting_date,
  subject_id,source_attribution,source_reference,provenance_notes,
  rights_status,audience_scope,status
 )
 values(
  'incourse','FUHSO Physiology End-of-Course Assessment · 2023-11-30',
  'U20','2023/2024','First Semester · End-of-Course Assessment','2023-11-30',
  'physiology',
  'Federal University of Health Sciences, Otukpo, Nigeria · College of Medicine · Department of Physiology',
  'FUHSO-PHYS-INC-2023-11-30-U20',
  'Source file: U20 PHYS 2nd Semester Nov-2023 (1).pdf. One-page paper headed End of course assessment test, dated 30 November 2023, Paper 1b, duration 60 minutes. Section: Short Answer Questions. Fifteen numbered questions are visible. No marks per question are printed on this page; no marks have been inferred. Handwritten ticks/circles are excluded from the transcription.',
  'pending','all_authenticated','draft'
 ) returning id
),
payload as (
 select * from jsonb_to_recordset($items$
[{"n":1,"label":"Question 1","prompt":"Write a short note on menstrual cycle abnormalities.","topic":"physiology"},{"n":2,"label":"Question 2","prompt":"Highlight factors that may inhibit spermatogenesis.","topic":"physiology"},{"n":3,"label":"Question 3","prompt":"Write a short note on the regulation, mechanism of action and metabolic effects of insulin.","topic":"physiology"},{"n":4,"label":"Question 4","prompt":"Iodine is necessary for thyroid hormone synthesis. Justify why iodide is used for the management of hyperthyroidism.","topic":"physiology"},{"n":5,"label":"Question 5","prompt":"Write short notes on the muscular layer of the gastrointestinal tract.","topic":"pi-motor-functions-of-the-gi-tract"},{"n":6,"label":"Question 6","prompt":"Write short notes on the enteric nervous system.","topic":"pi-motor-functions-of-the-gi-tract"},{"n":7,"label":"Question 7","prompt":"Write short notes on the following: (a) Zollinger-Ellison syndrome. (b) Intrinsic factor.","topic":"pi-accessory-organs"},{"n":8,"label":"Question 8","prompt":"List the composition and functions of gastric juice.","topic":"pi-accessory-organs"},{"n":9,"label":"Question 9","prompt":"What are pulmonary dead spaces? Comment on the types of dead spaces and their clinical significance.","topic":"pr-pulmonary-function-tests"},{"n":10,"label":"Question 10","prompt":"List the lung volumes and capacities.","topic":"pr-pulmonary-function-tests"},{"n":11,"label":"Question 11","prompt":"Write a short note on the functions of the kidney.","topic":"phys-renal-structure"},{"n":12,"label":"Question 12","prompt":"Write a short note on the functions of the skin.","topic":"phys-skin"},{"n":13,"label":"Question 13","prompt":"List factors regulating (affecting) glomerular filtration rate.","topic":"phys-renal-structure"},{"n":14,"label":"Question 14","prompt":"Write a short note on abnormal body temperature.","topic":"phys-temperature"},{"n":15,"label":"Question 15","prompt":"Write short note on the distribution and composition of body fluids.","topic":"pb-fluid-compartments"}]
$items$::jsonb) as p(n integer,label text,prompt text,topic text)
),
inserted as (
 insert into public.library_items(collection_id,sort_order,item_format,prompt,subject_id,topic_id,source_item_label,status)
 select c.id,p.n,'short_answer',p.prompt,'physiology',p.topic,p.label,'draft'
 from new_collection c cross join payload p returning id,sort_order
)
select count(*) as imported_source_questions from inserted;
do $$
declare c integer; q integer;
begin
 select count(*) into c from public.library_collections where source_reference='FUHSO-PHYS-INC-2023-11-30-U20' and collection_type='incourse' and status='draft' and rights_status='pending';
 select count(*) into q from public.library_items i join public.library_collections lc on lc.id=i.collection_id where lc.source_reference='FUHSO-PHYS-INC-2023-11-30-U20' and i.status='draft';
 if c<>1 then raise exception 'Expected 1 draft collection; found %.',c; end if;
 if q<>15 then raise exception 'Expected 15 source questions; found %.',q; end if;
end $$;
commit;
select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,count(i.id) as source_questions
from public.library_collections c left join public.library_items i on i.collection_id=c.id
where c.source_reference='FUHSO-PHYS-INC-2023-11-30-U20'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;
select i.sort_order,i.source_item_label,i.prompt from public.library_collections c
join public.library_items i on i.collection_id=c.id
where c.source_reference='FUHSO-PHYS-INC-2023-11-30-U20' order by i.sort_order;
