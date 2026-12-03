-- FUHSO U23 PHS 203 Blood, Body Fluids and Immunity · 2025/2026 End-of-Course Assessment
-- AI-authored proposed answer, qualitative rubric, MCQ and T/F derivatives.
-- Based on the single source question and seven subparts in the supplied photograph.
-- Educational draft only; not an official FUHSO answer. Faculty review required.
begin;

do $$
begin
 if not exists(select 1 from public.library_collections where source_reference='FUHSO-PHYS-INC-2026-U23-PHS203' and collection_type='incourse' and status='draft')
 then raise exception 'PHS203 source collection missing/not draft; enrichment aborted.'; end if;
 if (select count(*) from public.library_items i join public.library_collections c on c.id=i.collection_id where c.source_reference='FUHSO-PHYS-INC-2026-U23-PHS203')<>1
 then raise exception 'Expected one source question; enrichment aborted.'; end if;
end $$;

with payload as (
 select * from jsonb_to_recordset($payload$
[{"n":1,"answer":"**(A) Dehydration**\n**Definition:** Dehydration is a deficit of total body water relative to body solute, resulting in reduced body-water stores and, depending on the type, changes in extracellular-fluid volume and plasma osmolality. It may occur with or without a proportional loss of sodium.\n\n**Types:** (1) Isotonic dehydration: water and sodium are lost in roughly proportional amounts, so extracellular-fluid volume falls while plasma osmolality may remain near normal. (2) Hypertonic dehydration: water loss exceeds sodium loss, increasing extracellular osmolality and drawing water out of cells. (3) Hypotonic dehydration: sodium loss exceeds water loss, reducing extracellular osmolality and shifting water into cells. The clinical state depends on the magnitude, speed and cause of the loss.\n\n**Causes:** Inadequate intake or inability to obtain water; gastrointestinal losses from diarrhoea and vomiting; excessive sweating, fever or burns; renal water loss from osmotic diuresis (e.g. uncontrolled diabetes mellitus), diabetes insipidus or diuretic use; and fluid losses into third spaces. Infants, older adults and people with impaired thirst or mobility are particularly vulnerable.\n\n**Signs and symptoms:** Thirst, dry mouth and mucous membranes, reduced skin turgor (less reliable in older adults), reduced urine volume and concentrated urine, weakness, dizziness and postural hypotension. More severe volume depletion may cause tachycardia, poor peripheral perfusion, prolonged capillary refill, confusion, lethargy, shock and acute kidney injury. Hypertonicity may produce neurological symptoms because of cellular water loss. Findings vary with age, type and severity.\n\n**Treatment:** Assess airway, breathing, circulation, mental state, vital signs, urine output and likely cause; estimate severity and check electrolytes, glucose and renal function when indicated. Treat the cause and replace ongoing losses. Oral rehydration solution is appropriate for many patients who can drink and have functioning gastrointestinal absorption; its glucose and sodium facilitate intestinal sodium-water absorption. Severe dehydration, shock, inability to drink or major ongoing losses may require monitored intravenous isotonic crystalloid, with reassessment of perfusion, urine output and electrolytes. Correct hypernatraemia or hyponatraemia at a controlled rate according to the underlying disorder; avoid overly rapid correction. Continue appropriate nutrition and prevention measures.\n\n**(B) Fate of red blood cells**\nMature red blood cells circulate for about 120 days. As they age, membrane and metabolic changes make them less deformable and more likely to be recognised and removed by macrophages, especially in the spleen; the liver and bone marrow also participate. Macrophages phagocytose the cells and split haemoglobin into globin and haem. Globin is degraded to amino acids for reuse. Iron is removed from haem, transported in plasma bound to transferrin and stored as ferritin/haemosiderin or delivered to erythroid marrow for haemoglobin synthesis. The porphyrin ring is converted through biliverdin to unconjugated bilirubin, which travels bound to albumin to the liver, is conjugated and excreted in bile. Intestinal bacteria convert bilirubin products to urobilinogen; most is converted to stercobilin and excreted in faeces, while a small fraction is reabsorbed and ultimately excreted in urine as urobilin. Iron is conserved and recycled efficiently.\n\n**(C) Erythropoiesis**\nErythropoiesis is the production of red blood cells from haematopoietic stem cells. In fetal life, blood formation shifts from yolk sac to liver and spleen and finally to bone marrow. After birth, active red-marrow erythropoiesis occurs in many bones; in adults it is concentrated mainly in the axial skeleton and proximal ends of selected long bones.\n\nIn the marrow, multipotent haematopoietic stem cells give rise to myeloid progenitors and then erythroid progenitors (including BFU-E and CFU-E). The morphological sequence is proerythroblast, basophilic erythroblast, polychromatophilic erythroblast, orthochromatic erythroblast (normoblast), reticulocyte and mature erythrocyte. During maturation, cell size decreases, haemoglobin accumulates, the nucleus condenses and is extruded, and organelles are lost. Reticulocytes enter the circulation and mature over approximately one to two days.\n\nThe main regulator is erythropoietin (EPO), produced predominantly by renal interstitial fibroblast-like cells in response to reduced tissue oxygen delivery; the liver contributes, particularly in fetal life and to a lesser extent in adults. Hypoxia-inducible signalling increases EPO production. EPO acts on erythroid progenitors, especially CFU-E and early erythroblasts, promoting survival, proliferation and differentiation. Increased red-cell mass improves oxygen delivery and reduces the hypoxic stimulus, providing negative feedback.\n\nNormal erythropoiesis requires iron for haem, amino acids for globin, vitamin B12 and folate for DNA synthesis, and supportive nutrients such as vitamin B6, vitamin C and trace elements. Intrinsic factor-dependent vitamin B12 absorption in the terminal ileum and adequate iron absorption are important. EPO response is influenced by renal function, marrow health, inflammation and endocrine factors. Reduced erythropoiesis may result from iron, B12 or folate deficiency, chronic kidney disease, marrow failure or inflammation; increased production occurs with chronic hypoxia or inappropriate EPO stimulation.","rubric":"(A) Defines dehydration as body-water deficit; distinguishes isotonic, hypertonic and hypotonic forms by relative water/solute loss and osmolality; gives plausible intake/loss causes; identifies clinical features and severity signs; outlines oral versus IV replacement, treatment of cause, monitoring and safe correction of sodium disorders. (B) States approximate 120-day lifespan and macrophage clearance; explains globin recycling, iron transport/storage/reuse, and haem conversion to bilirubin with hepatic conjugation and faecal/urinary pigment excretion. (C) Defines erythropoiesis; outlines developmental sites and adult marrow distribution; gives the erythroid maturation sequence and key cellular changes; explains renal EPO/hypoxia regulation and negative feedback; identifies iron, B12, folate and other requirements.","mcqs":[{"question":"A patient loses proportionally more water than sodium. Which change is most likely in the extracellular fluid?","options":["Reduced osmolality","Increased osmolality","No change in osmolality in all cases","Complete absence of sodium"],"answer_index":1,"explanation":"Water loss in excess of sodium produces hypertonic dehydration and raises extracellular-fluid osmolality."},{"question":"The principal stimulus for increased erythropoietin secretion in an adult is:","options":["Increased arterial oxygen content","Reduced renal tissue oxygen delivery","Increased plasma calcium","High circulating red-cell mass"],"answer_index":1,"explanation":"Renal oxygen-sensing pathways increase EPO production when renal tissue oxygen delivery falls."}],"tf":[{"statement":"In isotonic dehydration, extracellular-fluid volume decreases while plasma osmolality may remain approximately unchanged.","answer":true,"explanation":"Water and sodium are lost in roughly proportional amounts."},{"statement":"Iron released during red-cell breakdown is normally lost completely in the faeces rather than recycled.","answer":false,"explanation":"Macrophage-derived iron is transported by transferrin and reused or stored."},{"statement":"Erythropoietin promotes survival and proliferation of erythroid progenitor cells in the bone marrow.","answer":true,"explanation":"EPO supports CFU-E and early erythroblast survival, proliferation and differentiation."}]}]
$payload$::jsonb) as p(n integer,answer text,rubric text,mcqs jsonb,tf jsonb)
),
targets as (
 select i.id,i.sort_order,p.answer,p.rubric,p.mcqs,p.tf
 from payload p join public.library_collections c on c.source_reference='FUHSO-PHYS-INC-2026-U23-PHS203'
 join public.library_items i on i.collection_id=c.id and i.sort_order=p.n
),
answers as (
 insert into public.library_answers(item_id,answer_kind,body,source_attribution,author_label,status)
 select id,'proposed_model',answer,
 'AI-authored educational draft based on the supplied PHS203 source question and standard physiology; not supplied by FUHSO and not an official answer key.',
 'AI-authored provisional model answer · faculty review required','draft'
 from targets t where not exists(select 1 from public.library_answers a where a.item_id=t.id and a.answer_kind='proposed_model')
 returning id
),
rubrics as (
 insert into public.library_rubric_criteria(item_id,sort_order,criterion,descriptor,marks,status)
 select id,1,'Assessment guide',rubric,null,'draft'
 from targets t where not exists(select 1 from public.library_rubric_criteria r where r.item_id=t.id)
 returning id
),
mcqs as (
 insert into public.library_derivatives(source_item_id,derivative_format,content,generation_method,provenance_notes,review_status)
 select t.id,'mcq',m.value,'AI-authored derivative from source item',
 'Provisional practice question; not copied from the source paper. Faculty review required before approval or release.','draft'
 from targets t cross join lateral jsonb_array_elements(t.mcqs) as m(value)
 where not exists(select 1 from public.library_derivatives d where d.source_item_id=t.id and d.derivative_format='mcq' and d.content->>'question'=m.value->>'question')
 returning id
),
tfs as (
 insert into public.library_derivatives(source_item_id,derivative_format,content,generation_method,provenance_notes,review_status)
 select t.id,'true_false',jsonb_build_object('question','Question '||t.sort_order||' · practice set 1','statements',t.tf),
 'AI-authored derivative from source item',
 'Three provisional true/false statements; not copied from the source paper. Faculty review required before approval or release.','draft'
 from targets t where not exists(select 1 from public.library_derivatives d where d.source_item_id=t.id and d.derivative_format='true_false' and d.content->>'question'='Question '||t.sort_order||' · practice set 1')
 returning id
)
select (select count(*) from answers) as proposed_answers_inserted,
       (select count(*) from rubrics) as rubrics_inserted,
       (select count(*) from mcqs) as mcq_derivatives_inserted,
       (select count(*) from tfs) as tf_sets_inserted;

do $$
declare a integer; r integer; m integer; t integer;
begin
 select count(*) into a from public.library_answers x join public.library_items i on i.id=x.item_id join public.library_collections c on c.id=i.collection_id where c.source_reference='FUHSO-PHYS-INC-2026-U23-PHS203' and x.answer_kind='proposed_model' and x.status='draft';
 select count(*) into r from public.library_rubric_criteria x join public.library_items i on i.id=x.item_id join public.library_collections c on c.id=i.collection_id where c.source_reference='FUHSO-PHYS-INC-2026-U23-PHS203' and x.status='draft';
 select count(*) into m from public.library_derivatives x join public.library_items i on i.id=x.source_item_id join public.library_collections c on c.id=i.collection_id where c.source_reference='FUHSO-PHYS-INC-2026-U23-PHS203' and x.derivative_format='mcq' and x.review_status='draft';
 select count(*) into t from public.library_derivatives x join public.library_items i on i.id=x.source_item_id join public.library_collections c on c.id=i.collection_id where c.source_reference='FUHSO-PHYS-INC-2026-U23-PHS203' and x.derivative_format='true_false' and x.review_status='draft';
 if a<>1 or r<>1 or m<>2 or t<>1 then raise exception 'PHS203 enrichment check failed: answers %, rubrics %, MCQs %, T/F sets %; expected 1,1,2,1.',a,r,m,t; end if;
end $$;

commit;

select i.sort_order,i.source_item_label,
 count(distinct a.id) filter(where a.answer_kind='proposed_model' and a.status='draft') as proposed_answers,
 count(distinct rc.id) filter(where rc.status='draft') as rubric_criteria,
 count(distinct d.id) filter(where d.derivative_format='mcq' and d.review_status='draft') as mcqs,
 count(distinct d.id) filter(where d.derivative_format='true_false' and d.review_status='draft') as tf_sets
from public.library_collections c join public.library_items i on i.collection_id=c.id
left join public.library_answers a on a.item_id=i.id
left join public.library_rubric_criteria rc on rc.item_id=i.id
left join public.library_derivatives d on d.source_item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2026-U23-PHS203'
group by i.id,i.sort_order,i.source_item_label order by i.sort_order;
