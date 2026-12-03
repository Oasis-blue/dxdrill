-- FUHSO U21 Neurophysiology II (PHS 307) Continuous Assessment · 27 June 2025
-- Source-only ingestion; rights pending and all records remain draft.
begin;

do $$
begin
 if exists(select 1 from public.library_collections where source_reference='FUHSO-PHYS-INC-2025-06-27-U21-PHS307-NEURO2')
 then raise exception 'U21 PHS307 Neurophysiology II CA already imported; inspect existing collection. No changes made.'; end if;
end $$;

with new_collection as (
 insert into public.library_collections(
  collection_type,title,cohort_label,academic_year,session_label,sitting_date,
  subject_id,source_attribution,source_reference,provenance_notes,
  rights_status,audience_scope,status
 )
 values(
  'incourse','FUHSO U21 Neurophysiology II (PHS 307) Continuous Assessment · 2025-06-27',
  'U21','2024/2025','300L MBBS · PHS 307 Neuroscience Neurophysiology II (2 CUs) · Continuous Assessment · 3rd Semester',
  '2025-06-27','physiology',
  'Federal University of Health Sciences, Otukpo, Benue State, Nigeria · Department of Physiology',
  'FUHSO-PHYS-INC-2025-06-27-U21-PHS307-NEURO2',
  'Source file: U21 PHYS 307 (Neuro II) 3rd Semester, June-2025 (1).pdf. One-page 300L MBBS Continuous Assessment for PHS 307 Neuroscience Neurophysiology II (2 CUs), 2024/2025 academic session, dated 27 June 2025. Instruction: answer any five questions and write legibly. Duration: 2 hours 5 minutes. Six numbered questions are visible. Question 1 has three subparts; Question 2 has three; Question 3 has two; Question 4 has four; Question 5 has four; Question 6 has five. Preserve the printed wording and mark allocations.',
  'pending','all_authenticated','draft'
 ) returning id
),
payload as (
 select * from jsonb_to_recordset($items$
[
 {"n":1,"label":"Question 1","prompt":"Write briefly on the following neurophysiological conditions: (A) Brown-Séquard syndrome (10 marks) (B) Functions of the thalamus (5 marks) (C) Thalamic syndrome (5 marks)"},
 {"n":2,"label":"Question 2","prompt":"Write on the physiology of pain under the following subheadings: (A) Pain pathways from the face and head (trigeminal system) (10 marks) (B) Gate control theory (5 marks) (C) Mechanism and clinical significance of referred pain (5 marks)"},
 {"n":3,"label":"Question 3","prompt":"Write short notes on the motor control system based on the following: (A) Stretch reflex (10 marks) (B) Basal ganglia: role in motor regulation and clinical disorders (e.g., Parkinsonism) (10 marks)"},
 {"n":4,"label":"Question 4","prompt":"Write an essay on the physiology of memory under the following subheadings: (A) Definition of memory (3 marks) (B) Physiological basis of memory (7 marks) (C) Memory consolidation – role of sleep and rehearsal (5 marks) (D) Applied physiology (5 marks)"},
 {"n":5,"label":"Question 5","prompt":"Write on the physiology of epilepsy and add a short note on EEG under the following subheadings: (A) Definition of epilepsy (3 marks) (B) Pathophysiology (4 marks) (C) Types of epilepsy (7 marks) (D) Short note on EEG (6 marks)"},
 {"n":6,"label":"Question 6","prompt":"Write short essays on the limbic system under the following subheadings: (A) Definition of the limbic system (3 marks) (B) Major anatomical components (4 marks) (C) The Papez circuit (diagram may be included) (5 marks) (D) Functions of the limbic system (4 marks) (E) Applied physiology (4 marks)"}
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
 {"question":1,"n":1,"label":"(A)","body":"Brown-Séquard syndrome (10 marks)"},
 {"question":1,"n":2,"label":"(B)","body":"Functions of the thalamus (5 marks)"},
 {"question":1,"n":3,"label":"(C)","body":"Thalamic syndrome (5 marks)"},
 {"question":2,"n":1,"label":"(A)","body":"Pain pathways from the face and head (trigeminal system) (10 marks)"},
 {"question":2,"n":2,"label":"(B)","body":"Gate control theory (5 marks)"},
 {"question":2,"n":3,"label":"(C)","body":"Mechanism and clinical significance of referred pain (5 marks)"},
 {"question":3,"n":1,"label":"(A)","body":"Stretch reflex (10 marks)"},
 {"question":3,"n":2,"label":"(B)","body":"Basal ganglia: role in motor regulation and clinical disorders (e.g., Parkinsonism) (10 marks)"},
 {"question":4,"n":1,"label":"(A)","body":"Definition of memory (3 marks)"},
 {"question":4,"n":2,"label":"(B)","body":"Physiological basis of memory (7 marks)"},
 {"question":4,"n":3,"label":"(C)","body":"Memory consolidation – role of sleep and rehearsal (5 marks)"},
 {"question":4,"n":4,"label":"(D)","body":"Applied physiology (5 marks)"},
 {"question":5,"n":1,"label":"(A)","body":"Definition of epilepsy (3 marks)"},
 {"question":5,"n":2,"label":"(B)","body":"Pathophysiology (4 marks)"},
 {"question":5,"n":3,"label":"(C)","body":"Types of epilepsy (7 marks)"},
 {"question":5,"n":4,"label":"(D)","body":"Short note on EEG (6 marks)"},
 {"question":6,"n":1,"label":"(A)","body":"Definition of the limbic system (3 marks)"},
 {"question":6,"n":2,"label":"(B)","body":"Major anatomical components (4 marks)"},
 {"question":6,"n":3,"label":"(C)","body":"The Papez circuit (diagram may be included) (5 marks)"},
 {"question":6,"n":4,"label":"(D)","body":"Functions of the limbic system (4 marks)"},
 {"question":6,"n":5,"label":"(E)","body":"Applied physiology (4 marks)"}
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
 where source_reference='FUHSO-PHYS-INC-2025-06-27-U21-PHS307-NEURO2'
 and collection_type='incourse' and status='draft' and rights_status='pending';
 select count(*) into q from public.library_items i
 join public.library_collections lc on lc.id=i.collection_id
 where lc.source_reference='FUHSO-PHYS-INC-2025-06-27-U21-PHS307-NEURO2' and i.status='draft';
 select count(*) into p from public.library_item_parts ip
 join public.library_items i on i.id=ip.item_id
 join public.library_collections lc on lc.id=i.collection_id
 where lc.source_reference='FUHSO-PHYS-INC-2025-06-27-U21-PHS307-NEURO2' and ip.status='draft';
 if c<>1 then raise exception 'Expected 1 draft collection; found %.',c; end if;
 if q<>6 then raise exception 'Expected 6 source questions; found %.',q; end if;
 if p<>21 then raise exception 'Expected 21 source subparts; found %.',p; end if;
end $$;

commit;

select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,
 count(distinct i.id) as source_questions,count(distinct ip.id) as source_subparts
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2025-06-27-U21-PHS307-NEURO2'
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status;

select i.sort_order,i.source_item_label,i.prompt,count(ip.id) as subparts
from public.library_collections c
join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2025-06-27-U21-PHS307-NEURO2'
group by i.id,i.sort_order,i.source_item_label,i.prompt order by i.sort_order;
