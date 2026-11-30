-- FUHSO Anatomy in-course source import · 2023 papers.
-- Source-faithful staging from the inspected transcription archive.
-- Imports two distinct papers / 12 top-level questions. Child wording and visible
-- marks are retained in each prompt. No answers, topics, derivatives or live-bank
-- records are created in this first source-ingestion step.
-- Rights remain pending and every collection/item remains draft.
begin;

do $$
begin
  if exists (
    select 1 from public.library_collections
    where source_reference in (
      'FUHSO-ANAT-INC-2023-05-19-U20',
      'FUHSO-ANAT-INC-2023-11-29-U20'
    )
  ) then
    raise exception 'One or more 2023 Anatomy in-course collections already exist; import aborted without changes.';
  end if;
end $$;

with src as (
  select * from jsonb_to_recordset($docs$
  [
    {
      "title":"FUHSO Anatomy In-course Assessment · 19 May 2023",
      "cohort":"U20",
      "session":"19 May 2023 · Paper 1: Essay",
      "date":"2023-05-19",
      "ref":"FUHSO-ANAT-INC-2023-05-19-U20",
      "filename":"U20 ANAT 1st Semester Incourse Assessment, 19-04-23.pdf",
      "notes":"Printed paper date is 19 May 2023; filename contains 19-04-23. Printed date retained as the sitting date. Two-page scanned source."
    },
    {
      "title":"FUHSO Anatomy In-course Assessment · 29 November 2023",
      "cohort":"U20",
      "session":"29 November 2023 · Paper 1: Essay",
      "date":"2023-11-29",
      "ref":"FUHSO-ANAT-INC-2023-11-29-U20",
      "filename":"U20 ANAT 2nd Semester Incourse Assessment, 29-11-23.pdf",
      "notes":"Two-page scanned source. A byte-identical duplicate copy was identified in the archive and is intentionally imported once."
    }
  ]$docs$::jsonb) as d(title text,cohort text,session text,date date,ref text,filename text,notes text)
)
insert into public.library_collections (
  collection_type,title,cohort_label,session_label,sitting_date,subject_id,
  source_attribution,source_reference,provenance_notes,rights_status,
  audience_scope,status
)
select 'incourse',d.title,d.cohort,d.session,d.date,'anatomy',
  'Federal University of Health Sciences, Otukpo · Department of Anatomy',
  d.ref,
  'Source file: '||d.filename||'. Source-faithful transcription from the archived visual-source review. '||d.notes||' Printed wording and visible subpart marks retained; no answers or unprinted marks inferred.',
  'pending','all_authenticated','draft'
from src d;

with payload as (
  select * from jsonb_to_recordset($items$
  [
    {"ref":"FUHSO-ANAT-INC-2023-05-19-U20","n":1,"label":"Section A 1","prompt":"A 42-year-old woman presented to the clinic with a left breast lump of 6 months’ duration. The lump increased rapidly in size associated with weight loss, poor appetite and abdominal swelling. Physical examination revealed nipple retraction, dimpling and peau d’orange. There was fixation to the underlying chest wall. There were enlarged lymph nodes in the right axilla. There was ascites (fluid collection) in the abdomen.\na. What is the most probable diagnosis? [1 mark]\nb. Explain the clinicoanatomical basis for nipple retraction, dimpling, peau d’orange and fixation. [2 marks]\nc. List the muscles deep to the breast. [1 mark]\nd. List four lymphatic drainage sites of the breast. [1 mark]"},
    {"ref":"FUHSO-ANAT-INC-2023-05-19-U20","n":2,"label":"Section A 2","prompt":"John sustained a left tibial fracture for which he was given bilateral axillary crutches to assist in mobilization. He noticed weakness in the wrists after a period of 4 weeks of using them.\na. What is the diagnosis? [1 mark]\nb. Explain the anatomico-clinical basis for the occurrence. [2 marks]\nc. What is Klumpke’s paralysis? [1 mark]\nd. What are the main features? [1 mark]"},
    {"ref":"FUHSO-ANAT-INC-2023-05-19-U20","n":3,"label":"Section A 3","prompt":"Southwestern Nigerians of Yoruba extraction have a high prevalence of pregnancies with multiple gestations.\na. State the three types of monozygotic twins and the mechanisms of their formation. [3 marks]\nb. What are conjoint twins and how are they formed? [2 marks]"},
    {"ref":"FUHSO-ANAT-INC-2023-05-19-U20","n":4,"label":"Section A 4","prompt":"What is the purpose of tissue clearing and what is the commonly used clearing agent? List three differences between manual and automatic tissue processing.\na. What is the purpose of tissue clearing and what is the commonly used clearing agent? [2 marks]\nb. List three differences between manual and automatic tissue processing. [3 marks]"},
    {"ref":"FUHSO-ANAT-INC-2023-05-19-U20","n":5,"label":"Section B 1","prompt":"An elderly woman slipped and fell in the bathroom sustaining a fracture of the femur.\na. Which part of the femur is likely to be fractured and why? [1 mark]\nb. What is the most common complication associated with intracapsular fractures of the hip? [1 mark]\nc. Why is this fracture common in females of this age? [1 mark]\nd. Briefly describe the anatomy of the proximal end of femur. [2 marks]"},
    {"ref":"FUHSO-ANAT-INC-2023-05-19-U20","n":6,"label":"Section B 2","prompt":"Deborah, a 26-year-old student was diagnosed with malaria after reporting to the hospital with severe headache, body pain, fever and chills. Her prescription included an intramuscular injection of paracetamol into the left gluteal region. She complained of severe electric shock-like pain when following the injection. Three hours later Deborah could not walk due to the pain and weakness in her left foot.\na. What is the most likely diagnosis? [1 mark]\nb. How could this injury have been prevented? [1 mark]\nc. What muscle is ideal for intramuscular injection in this region and why? [1 mark]\nd. What is the major action of the ideal muscle mentioned above and what happens when it is paralyzed? [1 mark]\ne. What is the relationship of the injured structure to the piriformis? [1 mark]"},
    {"ref":"FUHSO-ANAT-INC-2023-05-19-U20","n":7,"label":"Section B 3","prompt":"What is the “anatomical position”? What is circumduction? List two joints that could perform the movement. What is opposition? Make a note on the clinico-anatomical significance of the “anatomical position”.\na. What is the “anatomical position”? [1 mark]\nb. What is circumduction? List two joints that could perform the movement. [1 mark]\nc. What is opposition? [1 mark]\nd. Make a note on the clinico-anatomical significance of the “anatomical position”. [2 marks]"},
    {"ref":"FUHSO-ANAT-INC-2023-05-19-U20","n":8,"label":"Section B 4","prompt":"Answer the following:\na. Define stratified epithelia and list two types. [1 mark]\nb. Is pseudostratified columnar epithelium a simple or stratified epithelium, give reasons. [1 mark]\nc. List 4 anomalies of limb. [1 mark]\nd. List the major events in formation of fingernails. [2 marks]"},
    {"ref":"FUHSO-ANAT-INC-2023-11-29-U20","n":1,"label":"Q1","prompt":"A 65-year-old man presented to the Emergency Department of Federal University of Health Sciences Otukpo Teaching Hospital with complaints of sudden-onset severe chest pain involving the arm and neck. The pain was associated with shortness of breath. He had been a chain smoker and alcoholic and was found to be obese. He was diagnosed of having a myocardial infarction (also called “heart attack”).\na. Provide the anatomical basis for this development. [1 mark]\nb. What is cardiomegaly and how is it assessed on X-ray? [1 mark]\nc. In which lung is an aspirated foreign body likely to lodge? State two anatomical features that aid the occurrence. [1 mark]\nd. Write short notes on cardiac tamponade. [2 marks]"},
    {"ref":"FUHSO-ANAT-INC-2023-11-29-U20","n":2,"label":"Q2","prompt":"A 15-year-old teenager presented with complaints of fever, nausea and abdominal pain of a day duration. The abdominal pain was initially para-umbilical (located around the umbilicus) but later localized to the right iliac fossa. He was diagnosed of having acute appendicitis.\na. What are the anatomical explanations for the following in the patient described:\n   I. The initial paraumbilical pain. [1 mark]\n   II. The right iliac fossa pain. [1 mark]\nb. List the layers of the abdominal wall that will be traversed when making a grid iron incision at the McBurney’s point during appendicectomy. [1 mark]\nc. Enumerate the differences between the jejunum and ileum. [1 mark]\nd. Write short notes on the gross anatomy of the vermiform appendix. [2 marks]"},
    {"ref":"FUHSO-ANAT-INC-2023-11-29-U20","n":3,"label":"Q3","prompt":"A 23-year-old presented to a Primary health care facility with complaints of blood at the tip of the external urethral meatus following a fall astride a metal beam (straddle injury). A diagnosis of urethral injury was made.\na. What part of the urethra is most likely injured? [0.5 mark]\nb. State the structures urine will extravasate into in the case described above and explain the anatomical basis. [1 mark]\nc. Enumerate two anatomical features displayed by the scrotum that help it regulate the temperature of the testes. [0.5 mark]\nd. Name four structures that participate in the formation of the perineal body. [1 mark]\ne. Write short notes on the gross anatomy of the rectum. [2 marks]"},
    {"ref":"FUHSO-ANAT-INC-2023-11-29-U20","n":4,"label":"Q4","prompt":"Answer the following:\na. A newborn male had the mucosa of posterior wall of urinary bladder and ureteric orifices exposed. There was associated epispadias. The scrotal halves were widely separated. Briefly state the embryological basis for the anomaly.\nb. A newborn was noted not to be able to swallow as it frequently drooled saliva. It also immediately regurgitated milk when fed. A diagnosis of the common type of tracheoesophageal fistula and oesophageal atresia was made. Briefly state the embryological basis for the anomaly.\nc. 20-year-old Miss Cute won the women’s 100-metre dash in an Olympic race setting a record. Investigations showed that she had developed breasts, never had menstrual periods and had 46, XY chromosome constitution. Briefly state the embryological basis for the anomaly.\nd. With the aid of well labelled diagram, briefly describe the blood-air barrier."}
  ]$items$::jsonb) as p(ref text,n integer,label text,prompt text)
),
targets as (
  select c.id as collection_id,p.*
  from payload p
  join public.library_collections c on c.source_reference=p.ref
)
insert into public.library_items(collection_id,sort_order,item_format,prompt,subject_id,source_item_label,status)
select collection_id,n,'essay',prompt,'anatomy',label,'draft'
from targets
order by ref,n;

do $$
declare n integer;
begin
  select count(*) into n
  from public.library_items i
  join public.library_collections c on c.id=i.collection_id
  where c.source_reference in (
    'FUHSO-ANAT-INC-2023-05-19-U20',
    'FUHSO-ANAT-INC-2023-11-29-U20'
  );
  if n <> 12 then
    raise exception 'Expected 12 imported source questions; found %. Transaction rolled back.',n;
  end if;
end $$;

commit;

-- Verification: 2 draft collections, 12 draft source questions, rights pending.
select c.source_reference,c.title,c.sitting_date,c.rights_status,c.status,
       count(i.id) as source_questions
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
where c.source_reference in (
  'FUHSO-ANAT-INC-2023-05-19-U20',
  'FUHSO-ANAT-INC-2023-11-29-U20'
)
group by c.id,c.source_reference,c.title,c.sitting_date,c.rights_status,c.status
order by c.sitting_date;
