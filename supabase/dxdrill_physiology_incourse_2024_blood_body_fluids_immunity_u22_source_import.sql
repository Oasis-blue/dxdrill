-- FUHSO U22 200L MBBS Continuous Assessment in Blood, Body Fluids and Immunity (PHS 203)
-- Sitting date: 28 November 2024 · Academic session: 2024/2025
-- Source: U22 PHYS 203 (Blood) 1st Semester, Nov-2024 (1).jpeg
-- Source-only ingestion; rights pending and all records remain draft.
begin;

do $$
begin
 if exists(select 1 from public.library_collections where source_reference='FUHSO-PHYS-INC-2024-11-28-U22-PHS203-BLOOD')
 then raise exception 'U22 PHS203 Blood CA already imported; inspect existing collection. No changes made.'; end if;
end $$;

with new_collection as (
 insert into public.library_collections(
  collection_type,title,cohort_label,academic_year,session_label,sitting_date,
  subject_id,source_attribution,source_reference,provenance_notes,
  rights_status,audience_scope,status
 )
 values(
  'incourse','FUHSO Blood, Body Fluids and Immunity (PHS 203) Continuous Assessment · 2024-11-28',
  'U22','2024/2025','200L MBBS · Continuous Assessment','2024-11-28',
  'physiology',
  'Federal University of Health Sciences, Otukpo, Benue State, Nigeria · Department of Physiology',
  'FUHSO-PHYS-INC-2024-11-28-U22-PHS203-BLOOD',
  'Source file: U22 PHYS 203 (Blood) 1st Semester, Nov-2024 (1).jpeg. Header identifies 200L B MBBS Continuous Assessment in Blood, Body Fluids and Immunity (PHS 203), 2024/2025 session, dated 28 November 2024. Instruction: Answer all. Duration: 2 hours. Four numbered questions are visible; preserve printed mark allocations and the clinical case details.',
  'pending','all_authenticated','draft'
 ) returning id
),
payload as (
 select * from jsonb_to_recordset($items$
[
 {"n":1,"label":"Question 1","prompt":"Write an essay on hemostasis. (25 Marks)"},
 {"n":2,"label":"Question 2","prompt":"A. Briefly outline the different changes that occurs during the stages of the erythropoiesis. (12.5 Marks)\nB. Write short notes on the properties of WBC. (12.5 Marks)"},
 {"n":3,"label":"Question 3","prompt":"A. Compare and contrast innate and adaptive immunity. (17 marks)\nB. Mr. AB, a 20-year-old male, presents to the outpatient department of FUHSO clinic with history of frequent urination, excessive thirst and sores on his feet. His father was said to have a similar condition before he died. Investigations done revealed random blood sugar of 28 mmol/L (high). Use the information above to answer the following questions: (i) What is the name of the condition he has? (2 marks) (ii) The condition named above can be classed as? (2 marks) (iii) How will you treat this man? (2 marks) (iv) How will you advise him on healthy living? (2 marks)."},
 {"n":4,"label":"Question 4","prompt":"A. Write an essay on immunoglobulins under the following headings: definition, structure, classification, mechanism of actions, clinical implications. (18.5 marks)\nB. What do you understand by herd immunity? (6.25 marks)"}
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
 {"question":2,"n":1,"label":"A","body":"Briefly outline the different changes that occurs during the stages of the erythropoiesis. (12.5 Marks)"},
 {"question":2,"n":2,"label":"B","body":"Write short notes on the properties of WBC. (12.5 Marks)"},
 {"question":3,"n":1,"label":"A","body":"Compare and contrast innate and adaptive immunity. (17 marks)"},
 {"question":3,"n":2,"label":"B","body":"Clinical case: Mr. AB, a 20-year-old male, presents with frequent urination, excessive thirst and sores on his feet; his father had a similar condition. Random blood sugar is 28 mmol/L (high)."},
 {"question":3,"n":3,"label":"B(i)","body":"What is the name of the condition he has? (2 marks)"},
 {"question":3,"n":4,"label":"B(ii)","body":"The condition named above can be classed as? (2 marks)"},
 {"question":3,"n":5,"label":"B(iii)","body":"How will you treat this man? (2 marks)"},
 {"question":3,"n":6,"label":"B(iv)","body":"How will you advise him on healthy living? (2 marks)"},
 {"question":4,"n":1,"label":"A","body":"Write an essay on immunoglobulins under the following headings: definition, structure, classification, mechanism of actions, clinical implications. (18.5 marks)"},
 {"question":4,"n":2,"label":"B","body":"What do you understand by herd immunity? (6.25 marks)"}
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
 where source_reference='FUHSO-PHYS-INC-2024-11-28-U22-PHS203-BLOOD'
 and collection_type='incourse' and status='draft' and rights_status='pending';
 select count(*) into q from public.library_items i
 join public.library_collections lc on lc.id=i.collection_id
 where lc.source_reference='FUHSO-PHYS-INC-2024-11-28-U22-PHS203-BLOOD' and i.status='draft';
 select count(*) into p from public.library_item_parts ip
 join public.library_items i on i.id=ip.item_id
 join public.library_collections lc on lc.id=i.collection_id
 where lc.source_reference='FUHSO-PHYS-INC-2024-11-28-U22-PHS203-BLOOD' and ip.status='draft';
 if c<>1 then raise exception 'Expected 1 draft collection; found %.',c; end if;
 if q<>4 then raise exception 'Expected 4 source questions; found %.',q; end if;
 if p<>10 then raise exception 'Expected 10 source subparts; found %.',p; end if;
end $$;

commit;

select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,
 count(distinct i.id) as source_questions,count(distinct ip.id) as source_subparts
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-11-28-U22-PHS203-BLOOD'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;

select i.sort_order,i.source_item_label,i.prompt,count(ip.id) as subparts
from public.library_collections c
join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-11-28-U22-PHS203-BLOOD'
group by i.id,i.sort_order,i.source_item_label,i.prompt order by i.sort_order;
