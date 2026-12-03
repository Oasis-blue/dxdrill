-- FUHSO U23 PHS 201 Introduction to Physiology Continuous Assessment · 26 January 2026
-- AI-authored proposed answers, qualitative rubrics, MCQ and T/F derivatives.
-- Derived from the two source questions and seven subparts in the supplied photograph.
-- Educational drafts only; not official FUHSO answers. Faculty review required.
begin;

do $$
begin
  if not exists (
    select 1 from public.library_collections
    where source_reference='FUHSO-PHYS-INC-2026-01-26-U23-PHS201'
      and collection_type='incourse' and status='draft'
  ) then raise exception 'PHS201 source collection missing/not draft; enrichment aborted.'; end if;
  if (select count(*) from public.library_items i join public.library_collections c on c.id=i.collection_id
      where c.source_reference='FUHSO-PHYS-INC-2026-01-26-U23-PHS201')<>2
  then raise exception 'Expected two source questions; enrichment aborted.'; end if;
end $$;

with payload as (
 select * from jsonb_to_recordset($payload$
[{"n":1,"answer":"**(A) Homeostasis, positive and negative feedback**\nHomeostasis is the maintenance of a relatively stable internal environment within limits compatible with normal cellular function, despite changes in the external or internal environment. It is dynamic rather than absolutely constant. A typical control system includes a regulated variable, a receptor or sensor, an integrating centre, an effector and a response.\n\nIn **negative feedback**, the response opposes the initial change and moves the regulated variable back towards its normal range. For example, when core temperature rises, hypothalamic responses increase sweating and cutaneous vasodilatation; when temperature falls, shivering and vasoconstriction help restore it. Blood-glucose regulation by insulin and glucagon is another example. Negative feedback stabilises most physiological variables.\n\nIn **positive feedback**, the response amplifies the initial change, driving a process towards a defined endpoint. During labour, cervical stretch promotes oxytocin release, which strengthens uterine contractions and produces further cervical stretch until delivery. During blood clotting, activated clotting components promote activation of additional components. Positive feedback is less common and normally requires an event that terminates the cycle.\n\n**(B) Apoptosis and necrosis**\nApoptosis is regulated, energy-dependent cell death involving activation of intracellular signalling pathways and caspases. The cell shrinks, chromatin condenses, the nucleus fragments and the cell breaks into membrane-bound apoptotic bodies. The plasma membrane remains sufficiently intact for phagocytic removal, so inflammation is usually absent or minimal. Apoptosis occurs in normal development and tissue turnover and can remove damaged or potentially dangerous cells.\n\nNecrosis is cell death associated with severe injury such as ischaemia, toxins, infection or trauma. ATP depletion and membrane damage lead to cell and organelle swelling, loss of membrane integrity, leakage of intracellular contents and often inflammation in surrounding tissue. It is generally a pathological process. The distinction is a useful physiological comparison, although regulated necrotic pathways also exist.\n\n**(C) Cell organelles**\nCell organelles are specialised intracellular structures, many bounded by membranes, that perform particular functions needed for cell survival and activity. Examples include: (1) nucleus—stores most genetic material and regulates gene expression; (2) mitochondria—generate ATP by oxidative phosphorylation and participate in metabolic signalling; (3) rough endoplasmic reticulum—synthesises proteins destined for secretion, membranes or organelles; (4) smooth endoplasmic reticulum—lipid synthesis, detoxification and calcium storage; (5) Golgi apparatus—modifies, sorts and packages proteins and lipids. Other examples include lysosomes, peroxisomes, ribosomes and the cytoskeleton.","rubric":"(A) Defines homeostasis as dynamic stability of the internal environment; identifies sensor/receptor, control centre and effector; correctly contrasts negative feedback (opposes change, e.g. thermoregulation) with positive feedback (amplifies change to an endpoint, e.g. labour or clotting). (B) Compares regulated apoptosis with injury-associated necrosis using cell size, membrane integrity, nuclear/cellular changes, inflammation and physiological/pathological contexts; avoids claiming all necrosis is unregulated. (C) Defines organelles and lists five distinct examples with accurate functions.","mcqs":[{"question":"A rise in core temperature triggers sweating and cutaneous vasodilatation, which reduce body temperature. This is an example of:","options":["Positive feedback","Negative feedback","Feed-forward control only","An irreversible cascade"],"answer_index":1,"explanation":"The response opposes the initial rise in temperature and returns the regulated variable towards its normal range."},{"question":"Which feature most strongly distinguishes typical apoptosis from necrosis?","options":["Cell swelling with membrane rupture and inflammation","Caspase-mediated cell shrinkage with membrane-bound apoptotic bodies","Uncontrolled leakage of lysosomal enzymes into surrounding tissue","A universal requirement for bacterial infection"],"answer_index":1,"explanation":"Apoptosis is a regulated caspase-mediated process in which membrane-bound apoptotic bodies are cleared with little inflammation."}],"tf":[{"statement":"Negative feedback usually acts to oppose a deviation in a regulated physiological variable.","answer":true,"explanation":"Negative feedback reduces the initial disturbance and stabilises the variable."},{"statement":"Positive feedback is the principal mechanism responsible for maintaining most physiological variables near a set range.","answer":false,"explanation":"Most homeostatic control uses negative feedback; positive feedback amplifies a change until an endpoint."},{"statement":"Typical apoptosis preserves plasma-membrane integrity sufficiently to permit removal with little surrounding inflammation.","answer":true,"explanation":"Apoptotic bodies are usually phagocytosed before their contents spill into surrounding tissue."}]},{"n":2,"answer":"**(A) Muscle contraction and the sliding filament theory**\nA skeletal-muscle action potential spreads along the sarcolemma and down the transverse (T) tubules. Voltage-sensitive dihydropyridine receptors in the T-tubule membrane interact with ryanodine receptors in the sarcoplasmic reticulum, causing Ca²⁺ release into the sarcoplasm. Calcium binds to troponin C, producing a conformational change that moves tropomyosin away from myosin-binding sites on actin.\n\nEnergised myosin heads bind exposed actin sites to form cross-bridges. Release of inorganic phosphate and then ADP is associated with the power stroke, which pulls the thin filament towards the centre of the sarcomere. ATP then binds to myosin and causes detachment from actin. ATP hydrolysis re-cocks the myosin head so the cycle can repeat while Ca²⁺ and ATP remain available. Thin filaments slide past thick filaments; the filaments themselves do not appreciably shorten. The I band and H zone become narrower and the Z discs move closer, while the A-band length remains essentially constant. Relaxation follows when Ca²⁺ is pumped back into the sarcoplasmic reticulum by SERCA; calcium dissociates from troponin and tropomyosin again covers the binding sites.\n\n**(B) Graded membrane potential and action potential**\nA graded potential varies in amplitude with stimulus strength, may be depolarising or hyperpolarising, spreads decrementally, can summate in time and space, and is commonly generated in dendrites, cell bodies or sensory receptor regions. An action potential is an all-or-none regenerative change in membrane potential once threshold is reached; its amplitude is relatively constant, it propagates without decrement along excitable membrane, and it has absolute and relative refractory periods. Action potentials do not summate in amplitude; stimulus intensity is commonly encoded by firing frequency.\n\n**(C) Parts of the neuromuscular junction**\nThe neuromuscular junction includes the presynaptic motor-neuron terminal (containing acetylcholine vesicles and voltage-gated Ca²⁺ channels), the synaptic cleft with basal-lamina acetylcholinesterase, and the postsynaptic motor end plate of the muscle fibre (junctional folds containing nicotinic acetylcholine receptors and nearby voltage-gated Na⁺ channels). The terminal Schwann cell also covers and supports the synaptic terminal.\n\n**(D) All-or-none law**\nFor a single excitable muscle fibre or axon, a stimulus that reaches threshold initiates a full action potential of essentially fixed amplitude; a subthreshold stimulus does not initiate one. Increasing stimulus strength above threshold does not make an individual action potential larger. In whole muscle, stronger stimulation can produce greater force by recruiting additional motor units and by changing firing frequency; this does not violate the all-or-none behaviour of each fibre.","rubric":"(A) Describes excitation–contraction coupling (sarcolemma/T tubule, SR Ca²⁺ release), Ca²⁺–troponin–tropomyosin regulation, cross-bridge attachment/power stroke/detachment and ATP role, sliding-filament sarcomere changes, and Ca²⁺ reuptake during relaxation. (B) Correctly compares amplitude, stimulus dependence, polarity, propagation/decrement, summation and refractory periods. (C) Identifies presynaptic terminal, synaptic cleft/acetylcholinesterase, postsynaptic motor end plate/nicotinic receptors and supporting Schwann cell. (D) States threshold and fixed action-potential amplitude for a single fibre, and distinguishes this from recruitment/grading of whole-muscle force.","mcqs":[{"question":"During skeletal-muscle contraction, calcium initiates exposure of myosin-binding sites on actin by binding to:","options":["Tropomyosin","Troponin C","Myosin light-chain kinase","Actin ATPase"],"answer_index":1,"explanation":"Ca²⁺ binds troponin C, shifting the troponin–tropomyosin complex and exposing actin's myosin-binding sites."},{"question":"Which statement correctly describes a graded membrane potential?","options":["It always has a fixed amplitude once threshold is reached","It propagates without decrement over the entire axon","Its amplitude varies with stimulus strength and it may summate","It has an absolute refractory period identical to an action potential"],"answer_index":2,"explanation":"Graded potentials vary in amplitude, decay with distance and can summate."}],"tf":[{"statement":"During a normal skeletal-muscle cross-bridge cycle, ATP binding to myosin permits myosin to detach from actin.","answer":true,"explanation":"ATP binding reduces myosin's affinity for actin and allows cross-bridge detachment."},{"statement":"The A band becomes shorter as the sarcomere contracts according to the sliding filament theory.","answer":false,"explanation":"The A band corresponds to thick-filament length and remains essentially constant; the I band and H zone narrow."},{"statement":"At a neuromuscular junction, acetylcholine released from the motor-neuron terminal acts on nicotinic receptors at the motor end plate.","answer":true,"explanation":"ACh binds postsynaptic nicotinic ACh receptors, producing an end-plate potential."}]}]
$payload$::jsonb) as p(n integer,answer text,rubric text,mcqs jsonb,tf jsonb)
),
targets as (
 select i.id,i.sort_order,p.answer,p.rubric,p.mcqs,p.tf
 from payload p
 join public.library_collections c on c.source_reference='FUHSO-PHYS-INC-2026-01-26-U23-PHS201'
 join public.library_items i on i.collection_id=c.id and i.sort_order=p.n
),
answers as (
 insert into public.library_answers(item_id,answer_kind,body,source_attribution,author_label,status)
 select id,'proposed_model',answer,
 'AI-authored educational draft based on the supplied PHS201 source questions and standard physiology; not supplied by FUHSO and not an official answer key.',
 'AI-authored provisional model answer · faculty review required','draft'
 from targets t
 where not exists(select 1 from public.library_answers a where a.item_id=t.id and a.answer_kind='proposed_model')
 returning id
),
rubrics as (
 insert into public.library_rubric_criteria(item_id,sort_order,criterion,descriptor,marks,status)
 select id,1,'Assessment guide',rubric,null,'draft'
 from targets t
 where not exists(select 1 from public.library_rubric_criteria r where r.item_id=t.id)
 returning id
),
mcqs as (
 insert into public.library_derivatives(source_item_id,derivative_format,content,generation_method,provenance_notes,review_status)
 select t.id,'mcq',m.value,'AI-authored derivative from source item',
 'Provisional practice question; not copied from the source paper. Faculty review required before approval or release.','draft'
 from targets t cross join lateral jsonb_array_elements(t.mcqs) as m(value)
 where not exists(select 1 from public.library_derivatives d where d.source_item_id=t.id
  and d.derivative_format='mcq' and d.content->>'question'=m.value->>'question')
 returning id
),
tfs as (
 insert into public.library_derivatives(source_item_id,derivative_format,content,generation_method,provenance_notes,review_status)
 select t.id,'true_false',jsonb_build_object('question','Question '||t.sort_order||' · practice set 1','statements',t.tf),
 'AI-authored derivative from source item',
 'Three provisional true/false statements; not copied from the source paper. Faculty review required before approval or release.','draft'
 from targets t
 where not exists(select 1 from public.library_derivatives d where d.source_item_id=t.id
  and d.derivative_format='true_false'
  and d.content->>'question'='Question '||t.sort_order||' · practice set 1')
 returning id
)
select (select count(*) from answers) as proposed_answers_inserted,
       (select count(*) from rubrics) as rubrics_inserted,
       (select count(*) from mcqs) as mcq_derivatives_inserted,
       (select count(*) from tfs) as tf_sets_inserted;

do $$
declare a integer; r integer; m integer; t integer;
begin
 select count(*) into a from public.library_answers x join public.library_items i on i.id=x.item_id
 join public.library_collections c on c.id=i.collection_id
 where c.source_reference='FUHSO-PHYS-INC-2026-01-26-U23-PHS201' and x.answer_kind='proposed_model' and x.status='draft';
 select count(*) into r from public.library_rubric_criteria x join public.library_items i on i.id=x.item_id
 join public.library_collections c on c.id=i.collection_id
 where c.source_reference='FUHSO-PHYS-INC-2026-01-26-U23-PHS201' and x.status='draft';
 select count(*) into m from public.library_derivatives x join public.library_items i on i.id=x.source_item_id
 join public.library_collections c on c.id=i.collection_id
 where c.source_reference='FUHSO-PHYS-INC-2026-01-26-U23-PHS201' and x.derivative_format='mcq' and x.review_status='draft';
 select count(*) into t from public.library_derivatives x join public.library_items i on i.id=x.source_item_id
 join public.library_collections c on c.id=i.collection_id
 where c.source_reference='FUHSO-PHYS-INC-2026-01-26-U23-PHS201' and x.derivative_format='true_false' and x.review_status='draft';
 if a<>2 or r<>2 or m<>4 or t<>2 then
  raise exception 'PHS201 enrichment check failed: answers %, rubrics %, MCQs %, T/F sets %; expected 2,2,4,2.',a,r,m,t;
 end if;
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
where c.source_reference='FUHSO-PHYS-INC-2026-01-26-U23-PHS201'
group by i.id,i.sort_order,i.source_item_label order by i.sort_order;
