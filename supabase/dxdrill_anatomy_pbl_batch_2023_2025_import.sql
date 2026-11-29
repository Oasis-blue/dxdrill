-- FUHSO Anatomy PBL batch import: 8 distinct source collections / 45 cases.
-- Generated from the uploaded source documents. Source wording is retained.
-- Duplicate Abdomen and Upper Limbs copies are intentionally consolidated.
-- The compiled document contributes Lower Limbs cases; repeated Upper Limbs cases are not duplicated.
-- All records remain draft. Rights remain pending. No live question bank writes.
begin;
do $$
declare n integer;
begin
 if exists(select 1 from public.library_collections where source_reference in ('FUHSO-ANAT-PBL-ABDOMEN-UNDATED','FUHSO-ANAT-PBL-UPPER-LIMBS-2023-03','FUHSO-ANAT-PBL-HEAD-NECK-I-2024-01','FUHSO-ANAT-PBL-HEAD-NECK-II-2024-02','FUHSO-ANAT-PBL-THORAX-2024-07','FUHSO-ANAT-PBL-300L-2025-02-19','FUHSO-ANAT-PBL-300L-2025-03-05','FUHSO-ANAT-PBL-LOWER-LIMBS-COMPILATION')) then
   raise exception 'One or more PBL source collections already exist; import aborted without changes.';
 end if;
end $$;
with cs as (select * from jsonb_to_recordset(''::jsonb) as c(key text,title text,session text,ref text,topic text)),
it as (select * from jsonb_to_recordset(''::jsonb) as i(c text,label text,p text,topic text,supplied text)),
ins as (
 insert into public.library_items(collection_id,sort_order,item_format,prompt,subject_id,topic_id,source_item_label,status)
 select c.id,row_number() over(partition by it.c order by (regexp_replace(it.label,'\\D','','g'))::int),'case',it.p,'anatomy',coalesce(it.topic,cs.topic),it.label,'draft'
 from it join cs on cs.key=it.c join public.library_collections c on c.source_reference=cs.ref
 returning id,collection_id,source_item_label
) select count(*) into n from ins;
with cs as (select * from jsonb_to_recordset(''::jsonb) as c(key text,title text,session text,ref text,topic text)),
it as (select * from jsonb_to_recordset(''::jsonb) as i(c text,label text,p text,topic text,supplied text)),
ans as (
 insert into public.library_answers(item_id,answer_kind,body,source_attribution,author_label,status)
 select i.id,'proposed_model',it.supplied,'Based on answer material supplied in PBL QUESTIONS (2).docx; editorially condensed for import','Editorially condensed source-supplied draft · not verified or official','draft'
 from it join cs on cs.key=it.c join public.library_collections c on c.source_reference=cs.ref
 join public.library_items i on i.collection_id=c.id and i.source_item_label=it.label
 where it.supplied is not null
 returning id
) select count(*) into n from ans;
do $$
declare c integer; i integer; a integer;
begin
 select count(*) into c from public.library_collections where source_reference in ('FUHSO-ANAT-PBL-ABDOMEN-UNDATED','FUHSO-ANAT-PBL-UPPER-LIMBS-2023-03','FUHSO-ANAT-PBL-HEAD-NECK-I-2024-01','FUHSO-ANAT-PBL-HEAD-NECK-II-2024-02','FUHSO-ANAT-PBL-THORAX-2024-07','FUHSO-ANAT-PBL-300L-2025-02-19','FUHSO-ANAT-PBL-300L-2025-03-05','FUHSO-ANAT-PBL-LOWER-LIMBS-COMPILATION');
 select count(*) into i from public.library_items li join public.library_collections lc on lc.id=li.collection_id where lc.source_reference in ('FUHSO-ANAT-PBL-ABDOMEN-UNDATED','FUHSO-ANAT-PBL-UPPER-LIMBS-2023-03','FUHSO-ANAT-PBL-HEAD-NECK-I-2024-01','FUHSO-ANAT-PBL-HEAD-NECK-II-2024-02','FUHSO-ANAT-PBL-THORAX-2024-07','FUHSO-ANAT-PBL-300L-2025-02-19','FUHSO-ANAT-PBL-300L-2025-03-05','FUHSO-ANAT-PBL-LOWER-LIMBS-COMPILATION');
 select count(*) into a from public.library_answers la join public.library_items li on li.id=la.item_id join public.library_collections lc on lc.id=li.collection_id where lc.source_reference in ('FUHSO-ANAT-PBL-ABDOMEN-UNDATED','FUHSO-ANAT-PBL-UPPER-LIMBS-2023-03','FUHSO-ANAT-PBL-HEAD-NECK-I-2024-01','FUHSO-ANAT-PBL-HEAD-NECK-II-2024-02','FUHSO-ANAT-PBL-THORAX-2024-07','FUHSO-ANAT-PBL-300L-2025-02-19','FUHSO-ANAT-PBL-300L-2025-03-05','FUHSO-ANAT-PBL-LOWER-LIMBS-COMPILATION');
 if c<>8 then raise exception 'Expected 8 collections; found %',c; end if;
 if i<>45 then raise exception 'Expected 45 cases; found %',i; end if;
 if a<>5 then raise exception 'Expected 5 source-supplied draft answers; found %',a; end if;
end $$;
commit;

-- Verification 1: collection and case counts.
select c.title,c.session_label,c.status,c.rights_status,count(i.id) as cases
from public.library_collections c left join public.library_items i on i.collection_id=c.id
where c.source_reference in ('FUHSO-ANAT-PBL-ABDOMEN-UNDATED','FUHSO-ANAT-PBL-UPPER-LIMBS-2023-03','FUHSO-ANAT-PBL-HEAD-NECK-I-2024-01','FUHSO-ANAT-PBL-HEAD-NECK-II-2024-02','FUHSO-ANAT-PBL-THORAX-2024-07','FUHSO-ANAT-PBL-300L-2025-02-19','FUHSO-ANAT-PBL-300L-2025-03-05','FUHSO-ANAT-PBL-LOWER-LIMBS-COMPILATION')
group by c.id order by c.created_at,c.title;

-- Verification 2: imported cases and source-supplied answers.
select c.title,i.source_item_label,i.topic_id,i.status,a.answer_kind,a.status as answer_status,a.author_label
from public.library_collections c join public.library_items i on i.collection_id=c.id
left join public.library_answers a on a.item_id=i.id
where c.source_reference in ('FUHSO-ANAT-PBL-ABDOMEN-UNDATED','FUHSO-ANAT-PBL-UPPER-LIMBS-2023-03','FUHSO-ANAT-PBL-HEAD-NECK-I-2024-01','FUHSO-ANAT-PBL-HEAD-NECK-II-2024-02','FUHSO-ANAT-PBL-THORAX-2024-07','FUHSO-ANAT-PBL-300L-2025-02-19','FUHSO-ANAT-PBL-300L-2025-03-05','FUHSO-ANAT-PBL-LOWER-LIMBS-COMPILATION')
order by c.created_at,i.sort_order;
