-- FUHSO U20 Physiology · Special Senses · Essay Section
-- AI-authored proposed answers, qualitative rubrics, MCQ and T/F derivatives.
-- Based on the two source questions and seven source subparts in the supplied photograph.
-- Educational drafts only; not official FUHSO answers. Faculty review required.
begin;

do $$
begin
 if not exists(select 1 from public.library_collections where source_reference='FUHSO-PHYS-INC-U20-SPECIAL-SENSES' and collection_type='incourse' and status='draft')
 then raise exception 'U20 Special Senses source collection missing/not draft; enrichment aborted.'; end if;
 if (select count(*) from public.library_items i join public.library_collections c on c.id=i.collection_id where c.source_reference='FUHSO-PHYS-INC-U20-SPECIAL-SENSES')<>2
 then raise exception 'Expected two source questions; enrichment aborted.'; end if;
end $$;

with payload as (
 select * from jsonb_to_recordset($payload$
[{"n":1,"answer":"**Intraocular fluid (aqueous humour and vitreous body)**\n**Definition:** Intraocular fluids are the fluids within the eyeball that help maintain its internal environment, shape and optical function. They comprise aqueous humour in the anterior and posterior chambers and vitreous humour (vitreous body) in the vitreous chamber behind the lens.\n\n**Types:** (1) Aqueous humour is a clear, watery fluid occupying the posterior chamber (between iris and lens) and anterior chamber (between cornea and iris). (2) Vitreous humour is a transparent, gel-like material filling the large vitreous chamber between the lens and retina.\n\n**Functions:** Both contribute to maintaining the shape of the globe and support optical transparency. Aqueous humour supplies nutrients and oxygen to avascular structures such as the cornea and lens, removes metabolic waste, and helps maintain intraocular pressure. The vitreous body supports the retina, helps maintain the shape of the posterior eye and provides a transparent medium through which light passes.\n\n**Formation:** Aqueous humour is produced mainly by the non-pigmented ciliary epithelium of the ciliary processes, through active secretion and ultrafiltration/diffusion from the ciliary circulation. It enters the posterior chamber, passes through the pupil into the anterior chamber, and is continuously renewed. The vitreous body is formed largely during ocular development; in the adult it is a hydrated gel composed mainly of water with collagen fibres and hyaluronan, and it has a very slow turnover compared with aqueous humour.\n\n**Drainage:** Aqueous humour normally leaves the anterior chamber through the trabecular meshwork at the iridocorneal angle, enters Schlemm's canal and drains into collector channels and episcleral veins. A smaller proportion leaves by the uveoscleral pathway through the ciliary muscle and suprachoroidal tissues. The vitreous body does not have a comparable continuous drainage route; its water and solutes exchange slowly with surrounding ocular tissues.\n\n**Applied physiology:** Intraocular pressure reflects the balance between aqueous humour formation and outflow, together with downstream venous pressure and ocular compliance. Impaired aqueous outflow can raise intraocular pressure and contribute to glaucoma, which can damage the optic nerve and impair vision. Acute angle closure occurs when the drainage angle becomes obstructed, producing a rapid pressure rise and an ophthalmic emergency. Abnormalities of the vitreous, including age-related liquefaction or haemorrhage, can cause floaters and visual disturbance; vitreoretinal traction may contribute to retinal tears or detachment.","rubric":"Defines intraocular fluids and distinguishes aqueous humour from vitreous body by location and physical nature; lists the six requested headings; explains ocular support/optical roles and aqueous nutrition/waste removal; correctly identifies ciliary epithelium as the main aqueous source and describes posterior chamber → pupil → anterior chamber flow; explains trabecular/Schlemm canal and uveoscleral outflow; relates pressure/outflow disturbance to glaucoma and includes relevant vitreous pathology without treating vitreous as aqueous humour.","mcqs":[{"question":"Aqueous humour is produced mainly by the:","options":["Retinal pigment epithelium","Non-pigmented ciliary epithelium","Lens capsule","Corneal endothelium"],"answer_index":1,"explanation":"The non-pigmented ciliary epithelium of the ciliary processes is the principal site of aqueous humour secretion."},{"question":"The conventional drainage pathway for aqueous humour passes from the anterior chamber through the:","options":["Optic disc into the central retinal vein","Trabecular meshwork into Schlemm's canal","Vitreous body into the choroid","Lens zonules into the posterior chamber"],"answer_index":1,"explanation":"Aqueous humour exits through the trabecular meshwork at the iridocorneal angle and enters Schlemm's canal."}],"tf":[{"statement":"Aqueous humour passes from the posterior chamber through the pupil into the anterior chamber.","answer":true,"explanation":"This is the normal direction of aqueous flow after secretion by the ciliary processes."},{"statement":"The vitreous body is a clear watery fluid that is continuously secreted by the ciliary processes in the same way as aqueous humour.","answer":false,"explanation":"The vitreous is a hydrated gel with very slow turnover; aqueous humour is continuously produced by the ciliary epithelium."},{"statement":"Reduced aqueous humour outflow can increase intraocular pressure and contribute to glaucoma.","answer":true,"explanation":"Intraocular pressure depends in part on the balance between aqueous production and drainage."}]},{"n":2,"answer":"**Auditory transduction in the organ of Corti**\nAuditory transduction is the conversion of sound-induced mechanical vibration into electrical signals in the cochlea. The organ of Corti lies on the basilar membrane within the cochlear duct and contains inner and outer hair cells, supporting cells and the overlying tectorial membrane.\n\nSound waves collected by the external ear vibrate the tympanic membrane. The ossicles transmit and amplify these vibrations to the oval window, creating pressure waves in cochlear fluids. The resulting travelling wave moves the basilar membrane. The position of maximal basilar-membrane displacement depends on sound frequency: high frequencies peak near the base and low frequencies near the apex.\n\nRelative movement between the basilar and tectorial membranes bends the stereocilia on hair cells. Deflection towards the tallest stereocilia tensions tip links and opens mechanically gated transduction channels. Because endolymph is rich in potassium and has a positive electrical potential relative to the hair-cell interior, K⁺ enters the hair cell and depolarises it. Voltage-gated Ca²⁺ channels open at the basal end, calcium enters, and glutamate is released onto afferent fibres of the spiral ganglion. These fibres form the cochlear division of cranial nerve VIII and carry action potentials to the brainstem auditory pathways.\n\nDeflection in the opposite direction closes transduction channels and hyperpolarises the hair cell, reducing neurotransmitter release. Inner hair cells provide most auditory afferent signalling. Outer hair cells change length in response to receptor potentials through prestin, feeding mechanical energy back into the basilar membrane; this cochlear amplifier increases sensitivity and sharpens frequency selectivity. Thus, sound frequency is represented partly by the place of maximal basilar-membrane vibration, while sound intensity is represented by the magnitude of hair-cell activation and auditory-nerve firing.","rubric":"Defines auditory transduction as conversion of mechanical vibration to electrical signalling; identifies organ of Corti location and hair cells; traces sound transmission through tympanic membrane/ossicles/oval window to cochlear travelling wave and basilar membrane; explains stereociliary deflection, tip-link channel opening, K⁺ influx from endolymph, depolarisation, Ca²⁺ entry and glutamate release to spiral ganglion afferents; distinguishes inner hair-cell sensory role from outer hair-cell amplification and relates tonotopic place coding to frequency.","mcqs":[{"question":"Deflection of cochlear hair-cell stereocilia towards the tallest stereocilia normally causes:","options":["Closure of all mechanically gated channels and hyperpolarisation","Opening of mechanically gated channels and K⁺ entry from endolymph","Immediate inhibition of calcium entry at the basal pole","Release of acetylcholine into the scala tympani"],"answer_index":1,"explanation":"Tip-link tension opens mechanotransduction channels; K⁺ enters from potassium-rich endolymph and depolarises the hair cell."},{"question":"The main role of outer hair cells in cochlear function is to:","options":["Generate endolymph","Amplify and sharpen basilar-membrane responses","Form the auditory nerve","Transmit sound through the ossicles"],"answer_index":1,"explanation":"Outer hair-cell electromotility, mediated by prestin, provides the cochlear amplifier."}],"tf":[{"statement":"The organ of Corti rests on the basilar membrane within the cochlear duct.","answer":true,"explanation":"The organ of Corti is the sensory epithelium situated on the basilar membrane."},{"statement":"Potassium entry from endolymph contributes to depolarisation of cochlear hair cells when stereocilia are deflected in the excitatory direction.","answer":true,"explanation":"Endolymph is potassium-rich, and opening of mechanotransduction channels permits K⁺ influx."},{"statement":"Outer hair cells provide the majority of auditory-nerve afferent output to the brain.","answer":false,"explanation":"Inner hair cells provide most auditory afferent signalling; outer hair cells mainly amplify and tune cochlear mechanics."}]}]
$payload$::jsonb) as p(n integer,answer text,rubric text,mcqs jsonb,tf jsonb)
),
targets as (
 select i.id,i.sort_order,p.answer,p.rubric,p.mcqs,p.tf
 from payload p join public.library_collections c on c.source_reference='FUHSO-PHYS-INC-U20-SPECIAL-SENSES'
 join public.library_items i on i.collection_id=c.id and i.sort_order=p.n
),
answers as (
 insert into public.library_answers(item_id,answer_kind,body,source_attribution,author_label,status)
 select id,'proposed_model',answer,
 'AI-authored educational draft based on the supplied U20 Special Senses source question and standard physiology; not supplied by FUHSO and not an official answer key.',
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
 select count(*) into a from public.library_answers x join public.library_items i on i.id=x.item_id join public.library_collections c on c.id=i.collection_id where c.source_reference='FUHSO-PHYS-INC-U20-SPECIAL-SENSES' and x.answer_kind='proposed_model' and x.status='draft';
 select count(*) into r from public.library_rubric_criteria x join public.library_items i on i.id=x.item_id join public.library_collections c on c.id=i.collection_id where c.source_reference='FUHSO-PHYS-INC-U20-SPECIAL-SENSES' and x.status='draft';
 select count(*) into m from public.library_derivatives x join public.library_items i on i.id=x.source_item_id join public.library_collections c on c.id=i.collection_id where c.source_reference='FUHSO-PHYS-INC-U20-SPECIAL-SENSES' and x.derivative_format='mcq' and x.review_status='draft';
 select count(*) into t from public.library_derivatives x join public.library_items i on i.id=x.source_item_id join public.library_collections c on c.id=i.collection_id where c.source_reference='FUHSO-PHYS-INC-U20-SPECIAL-SENSES' and x.derivative_format='true_false' and x.review_status='draft';
 if a<>2 or r<>2 or m<>4 or t<>2 then raise exception 'U20 Special Senses enrichment check failed: answers %, rubrics %, MCQs %, T/F sets %; expected 2,2,4,2.',a,r,m,t; end if;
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
where c.source_reference='FUHSO-PHYS-INC-U20-SPECIAL-SENSES'
group by i.id,i.sort_order,i.source_item_label order by i.sort_order;
