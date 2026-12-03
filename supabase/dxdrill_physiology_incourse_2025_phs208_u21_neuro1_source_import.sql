-- FUHSO U21 Neurophysiology I (PHS 208) Continuous Assessment · 28 July 2025
-- Source-only ingestion; rights pending and all records remain draft.
begin;

do $$
begin
 if exists(select 1 from public.library_collections where source_reference='FUHSO-PHYS-INC-2025-07-28-U21-PHS208-NEURO1')
 then raise exception 'U21 PHS208 Neurophysiology I CA already imported; inspect existing collection. No changes made.'; end if;
end $$;

with new_collection as (
 insert into public.library_collections(
  collection_type,title,cohort_label,academic_year,session_label,sitting_date,
  subject_id,source_attribution,source_reference,provenance_notes,
  rights_status,audience_scope,status
 )
 values(
  'incourse','FUHSO U21 Neurophysiology I (PHS 208) Continuous Assessment · 2025-07-28',
  'U21','2024/2025','200L MBBS · Neurophysiology I (PHS 208) · Continuous Assessment · 3rd Semester',
  '2025-07-28','physiology',
  'Federal University of Health Sciences, Otukpo, Benue State, Nigeria · College of Medicine · Department of Physiology',
  'FUHSO-PHYS-INC-2025-07-28-U21-PHS208-NEURO1',
  'Source file: U21 PHYS 208 (Neuro I) 3rd Semester, July-2025.pdf. One-page Neurophysiology I (PHS 208) Continuous Assessment dated 28 July 2025. Instruction: Answer question 1 and any other question. Duration: 1 hour. Three numbered questions are visible. Question 1 has parts A–B; Question 2 has parts A–D; Question 3 has parts A–D. Preserve the original prompts and mark allocations.',
  'pending','all_authenticated','draft'
 ) returning id
),
payload as (
 select * from jsonb_to_recordset($items$
[
 {"n":1,"label":"Question 1","prompt":"(A) Briefly describe parts of the brain. (10 marks) (B) With the aid of a diagram describe the neuron. (10 marks)"},
 {"n":2,"label":"Question 2","prompt":"(A) Define synapse. (5 marks) (B) Briefly describe types of synapses. Add a note on synaptic connections. (5 marks) (C) Differentiate between EPSPs and IPSPs. (5 marks) (D) List 5 Properties of Neurotransmitters. (5 marks)"},
 {"n":3,"label":"Question 3","prompt":"(A) Define receptors. (5 marks) (B) Classify receptors. (5 marks) (C) List 5 skin receptors. (5 marks) (D) Write short notes on classification of axons. (5 marks)"}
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
 {"question":1,"n":1,"label":"(A)","body":"Briefly describe parts of the brain. (10 marks)"},
 {"question":1,"n":2,"label":"(B)","body":"With the aid of a diagram describe the neuron. (10 marks)"},
 {"question":2,"n":1,"label":"(A)","body":"Define synapse. (5 marks)"},
 {"question":2,"n":2,"label":"(B)","body":"Briefly describe types of synapses. Add a note on synaptic connections. (5 marks)"},
 {"question":2,"n":3,"label":"(C)","body":"Differentiate between EPSPs and IPSPs. (5 marks)"},
 {"question":2,"n":4,"label":"(D)","body":"List 5 Properties of Neurotransmitters. (5 marks)"},
 {"question":3,"n":1,"label":"(A)","body":"Define receptors. (5 marks)"},
 {"question":3,"n":2,"label":"(B)","body":"Classify receptors. (5 marks)"},
 {"question":3,"n":3,"label":"(C)","body":"List 5 skin receptors. (5 marks)"},
 {"question":3,"n":4,"label":"(D)","body":"Write short notes on classification of axons. (5 marks)"}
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
 where source_reference='FUHSO-PHYS-INC-2025-07-28-U21-PHS208-NEURO1'
 and collection_type='incourse' and status='draft' and rights_status='pending';
 select count(*) into q from public.library_items i
 join public.library_collections lc on lc.id=i.collection_id
 where lc.source_reference='FUHSO-PHYS-INC-2025-07-28-U21-PHS208-NEURO1' and i.status='draft';
 select count(*) into p from public.library_item_parts ip
 join public.library_items i on i.id=ip.item_id
 join public.library_collections lc on lc.id=i.collection_id
 where lc.source_reference='FUHSO-PHYS-INC-2025-07-28-U21-PHS208-NEURO1' and ip.status='draft';
 if c<>1 then raise exception 'Expected 1 draft collection; found %.',c; end if;
 if q<>3 then raise exception 'Expected 3 source questions; found %.',q; end if;
 if p<>10 then raise exception 'Expected 10 source subparts; found %.',p; end if;
end $$;

commit;

select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,
 count(distinct i.id) as source_questions,count(distinct ip.id) as source_subparts
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2025-07-28-U21-PHS208-NEURO1'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;

select i.sort_order,i.source_item_label,i.prompt,count(ip.id) as subparts
from public.library_collections c
join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2025-07-28-U21-PHS208-NEURO1'
group by i.id,i.sort_order,i.source_item_label,i.prompt order by i.sort_order;
