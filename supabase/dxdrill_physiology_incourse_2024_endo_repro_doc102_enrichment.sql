-- FUHSO U21 Physiology · DOC-102 enrichment pack
-- Proposed model answers, qualitative marking rubrics, MCQ and T/F derivatives.
-- All material is AI-authored provisional educational content, NOT an official key.
-- The source paper prints no marks; rubric criteria intentionally have no invented mark allocations.
-- Source collection and original prompts remain unchanged. All enrichment remains draft.
begin;

do $$
begin
  if not exists (
    select 1 from public.library_collections
    where source_reference='FUHSO-PHYS-INC-2024-10-04-U21-DOC-102'
      and collection_type='incourse' and status='draft'
  ) then
    raise exception 'DOC-102 source collection missing or not draft; enrichment aborted.';
  end if;
  if (select count(*) from public.library_items i
      join public.library_collections c on c.id=i.collection_id
      where c.source_reference='FUHSO-PHYS-INC-2024-10-04-U21-DOC-102') <> 4 then
    raise exception 'DOC-102 must contain exactly four source questions; enrichment aborted.';
  end if;
end $$;

with payload as (
  select * from jsonb_to_recordset($payload$
  [
    {
      "n":1,
      "answer":"**(a) Definition**\nPuberty is the period of biological development during which a child becomes sexually mature and acquires the capacity for reproduction. It involves maturation of the hypothalamic–pituitary–gonadal (HPG) axis, development of secondary sexual characteristics, a growth spurt and eventual reproductive function.\n\n**(b) Physiology of puberty**\nThe central event is reactivation of pulsatile hypothalamic gonadotropin-releasing hormone (GnRH) secretion after childhood quiescence. GnRH stimulates anterior-pituitary gonadotrophs to release luteinising hormone (LH) and follicle-stimulating hormone (FSH). In males, LH stimulates Leydig cells to produce testosterone, while FSH acts on Sertoli cells to support spermatogenesis. In females, FSH promotes follicular development and oestrogen production; LH supports theca-cell androgen production, ovulation and corpus-luteum function. Gonadal steroids produce maturation of reproductive organs and secondary sexual characteristics. Adrenal androgen production (adrenarche) contributes to pubic/axillary hair and body odour but is distinct from activation of the HPG axis. Growth hormone and IGF-1 contribute to the pubertal growth spurt; epiphyseal maturation and eventual closure are influenced particularly by oestrogen in both sexes. Puberty is accompanied by changes in body composition, bone mass, skin activity and emotional/social development.\n\n**(c) Role of genes and hormones**\nGenes determine the developmental programme, timing and capacity for pubertal progression. GnRH neuronal development and activation involve several regulatory genes and pathways, including KISS1/KISS1R and MKRN3; loss-of-function or gain-of-function variants in relevant pathways can delay or advance puberty. The sex-chromosome complement and genes involved in gonadal development determine gonadal differentiation and influence the hormonal environment. Hormones are the immediate effectors: GnRH drives LH/FSH release; LH and FSH stimulate gonadal steroidogenesis and gametogenic support; testosterone, oestrogens and progesterone promote reproductive maturation and secondary sexual characteristics; GH/IGF-1 support linear growth; and adrenal androgens contribute to adrenarche. Feedback by gonadal steroids and inhibin regulates hypothalamic and pituitary activity. The timing of normal puberty reflects interaction between genetic predisposition, nutrition, general health and environmental influences.",
      "rubric":"(a) Defines puberty as attainment of sexual/reproductive maturity. (b) Explains HPG-axis reactivation, pulsatile GnRH, LH/FSH, male and female gonadal actions, secondary sexual characteristics and growth changes; distinguishes adrenarche from gonadarche. (c) Explains genetic regulation and the roles of GnRH, gonadotropins, gonadal steroids and GH/IGF-1, including feedback.",
      "mcqs":[
        {"question":"The key neuroendocrine event that initiates central puberty is increased pulsatile secretion of which hormone?","options":["Thyrotropin-releasing hormone","Gonadotropin-releasing hormone","Corticotropin","Prolactin"],"answer_index":1,"explanation":"Reactivation of pulsatile hypothalamic GnRH stimulates pituitary LH and FSH secretion."},
        {"question":"In the male, luteinising hormone primarily stimulates which cells?","options":["Sertoli cells","Leydig cells","Spermatids","Prostate epithelial cells"],"answer_index":1,"explanation":"LH stimulates Leydig-cell testosterone production; FSH acts mainly on Sertoli cells."}
      ],
      "tf":[
        {"statement":"Pulsatile hypothalamic GnRH stimulates the anterior pituitary to release LH and FSH.","answer":true,"explanation":"GnRH acts on anterior-pituitary gonadotrophs to promote gonadotropin secretion."},
        {"statement":"Adrenarche and activation of the hypothalamic–pituitary–gonadal axis are identical processes.","answer":false,"explanation":"Adrenarche is increased adrenal androgen production and is distinct from gonadarche/HPG-axis activation."},
        {"statement":"Oestrogen contributes to epiphyseal maturation in both males and females.","answer":true,"explanation":"Oestrogen is important for growth-plate maturation and closure in both sexes."}
      ]
    },
    {
      "n":2,
      "answer":"**(1) Union of male and female gametes in man**\nThe process is fertilisation, usually occurring in the ampullary region of the uterine tube. In the male, spermatozoa are produced in the seminiferous tubules, mature and are stored in the epididymis, and are transported through the vas deferens and ejaculatory ducts into the urethra during ejaculation. Seminal-vesicle, prostatic and bulbourethral secretions contribute to semen. During intercourse, semen is deposited in the female reproductive tract. Sperm move through the cervix and uterus towards the uterine tube, aided by their motility and female-tract contractions.\n\nSperm undergo capacitation in the female reproductive tract, which changes the sperm membrane and enables the acrosome reaction. Contact with the oocyte's surrounding investments, including cumulus cells and zona pellucida, facilitates acrosomal enzyme release and penetration. One sperm fuses with the oocyte plasma membrane. The oocyte then completes meiosis II, and cortical/zona reactions help prevent polyspermy. The male and female pronuclei form and their genetic material combines at syngamy, restoring the diploid chromosome number and producing a zygote. Cleavage follows as the embryo travels towards the uterus; the blastocyst later implants in the endometrium.\n\n**(2) Why the fetus, as a graft, is not normally destroyed by the mother**\nThe fetus is genetically distinct from the mother and expresses paternal antigens, but pregnancy is not a conventional graft situation. Maternal–fetal immune tolerance is local and actively regulated at the maternal–fetal interface. The syncytiotrophoblast forms the principal interface with maternal blood and does not express the classical HLA molecules in the same way as most nucleated cells. Extravillous trophoblast expresses a specialised pattern, including HLA-C and non-classical HLA-E and HLA-G, which interact with uterine natural killer cells and other immune cells in a tolerogenic manner. Regulatory T cells help suppress harmful fetal-antigen-directed responses. Local cytokines, immune-regulatory molecules and controlled complement activity support tolerance. The placenta also provides an anatomical and functional interface that regulates exchange and immune-cell contact; it is not an absolute barrier. Maternal immunity is not globally switched off: protective innate and adaptive responses remain active. These mechanisms allow maternal defence against infection while supporting fetal survival.",
      "rubric":"Explains the route of sperm production, transport and deposition; capacitation, acrosome reaction, penetration, membrane fusion, prevention of polyspermy, pronuclear union and zygote formation. For fetal tolerance, explains the specialised trophoblast/HLA interface, regulatory T cells, uterine NK-cell interactions and local immune regulation without claiming maternal immunity is globally suppressed.",
      "mcqs":[
        {"question":"In humans, fertilisation most commonly occurs in which part of the uterine tube?","options":["Isthmus","Ampulla","Intramural part","Fimbria of the infundibulum"],"answer_index":1,"explanation":"The ampullary region is the usual site of fertilisation."},
        {"question":"Capacitation of spermatozoa primarily makes them capable of:","options":["Completing spermatogenesis","Undergoing the acrosome reaction and fertilising the oocyte","Implanting in the endometrium","Forming the placenta"],"answer_index":1,"explanation":"Capacitation in the female tract prepares sperm for hyperactivated motility and the acrosome reaction."}
      ],
      "tf":[
        {"statement":"The ampulla of the uterine tube is the usual site of human fertilisation.","answer":true,"explanation":"Most fertilisation occurs in the ampullary region."},
        {"statement":"Capacitation normally occurs during sperm transit through the female reproductive tract.","answer":true,"explanation":"Female-tract exposure produces functional membrane changes needed for fertilisation."},
        {"statement":"Maternal immune tolerance during pregnancy means that the mother's entire immune system is inactive.","answer":false,"explanation":"Tolerance is regulated and concentrated at the maternal–fetal interface; systemic immunity remains functional."}
      ]
    },
    {
      "n":3,
      "answer":"**Schema of the hypothalamo-pituitary system**\n\nHypothalamus (releasing/inhibiting hormones) → hypophyseal portal vessels → anterior pituitary (adenohypophysis) → TSH, ACTH, LH, FSH, GH and prolactin → target endocrine glands/tissues.\n\nHypothalamic supraoptic and paraventricular nuclei synthesise ADH (vasopressin) and oxytocin → transport down hypothalamo-hypophyseal axons → storage and release from posterior pituitary (neurohypophysis).\n\n**Functional explanation**\nThe hypothalamus links the nervous and endocrine systems. It secretes releasing and inhibiting hormones into the primary capillary plexus of the median eminence; these pass through portal veins to regulate anterior-pituitary hormone secretion. TRH stimulates TSH (and can stimulate prolactin); CRH stimulates ACTH; GnRH stimulates LH and FSH; GHRH stimulates GH; somatostatin inhibits GH (and TSH); dopamine tonically inhibits prolactin. TSH stimulates thyroid hormone synthesis and release. ACTH stimulates adrenal cortical glucocorticoid secretion. LH and FSH regulate gonadal steroid secretion, gametogenesis, ovulation and testicular function. GH promotes growth partly through IGF-1 and has metabolic actions. Prolactin promotes milk synthesis.\n\nThe posterior pituitary does not synthesise its hormones; it stores and releases ADH and oxytocin made in the hypothalamus. ADH increases renal collecting-duct water reabsorption and, at higher concentrations, causes vasoconstriction. Oxytocin stimulates uterine contraction during labour and milk ejection during breastfeeding. Pituitary and hypothalamic hormones are regulated by feedback from target-gland hormones and by neural, osmotic and physiological signals.\n\n**Source wording note:** the paper says “Anterior and pituitary hormones”. This answer interprets the intended syllabus topic as anterior- and posterior-pituitary hormones because the question asks for the hypothalamo-pituitary schema; the original transcription remains unchanged.",
      "rubric":"Provides a correctly labelled hypothalamus–portal system–anterior pituitary pathway and hypothalamic-neuron–posterior pituitary pathway. Explains anterior-pituitary hormones and their principal targets/actions; correctly states that ADH and oxytocin are synthesised in the hypothalamus and released from the posterior pituitary. Recognises feedback regulation. The interpretation of the source's ambiguous wording is explicitly disclosed.",
      "mcqs":[
        {"question":"Which statement about the posterior pituitary is correct?","options":["It synthesises TSH and ACTH","It synthesises ADH in its own endocrine cells","It stores and releases ADH and oxytocin synthesised in the hypothalamus","It secretes GnRH into the portal circulation"],"answer_index":2,"explanation":"ADH and oxytocin are synthesised in hypothalamic neurons and transported to the posterior pituitary for storage and release."},
        {"question":"Which hypothalamic hormone normally inhibits prolactin secretion?","options":["Dopamine","GnRH","CRH","GHRH"],"answer_index":0,"explanation":"Hypothalamic dopamine exerts tonic inhibition of prolactin release."}
      ],
      "tf":[
        {"statement":"Hypothalamic releasing hormones reach the anterior pituitary through the hypophyseal portal circulation.","answer":true,"explanation":"The portal vessels deliver hypothalamic factors to anterior-pituitary cells."},
        {"statement":"The posterior pituitary synthesises ADH and oxytocin.","answer":false,"explanation":"They are synthesised in hypothalamic nuclei and stored/released by the posterior pituitary."},
        {"statement":"ACTH stimulates the adrenal cortex.","answer":true,"explanation":"ACTH primarily promotes glucocorticoid synthesis and secretion from the adrenal cortex."}
      ]
    },
    {
      "n":4,
      "answer":"**(i) Syndrome of inappropriate antidiuretic hormone secretion (SIADH)**\nSIADH is persistent or excessive ADH action despite plasma conditions that should suppress ADH, causing impaired renal free-water excretion. Water retention produces dilutional hyponatraemia and low plasma osmolality; urine remains inappropriately concentrated and urine sodium is often not low in a patient with otherwise clinically euvolaemic status. Causes include CNS disease, pulmonary disease, malignancy (classically small-cell lung carcinoma), drugs and postoperative states. Symptoms range from nausea, headache and confusion to seizures and coma, depending on severity and speed of sodium decline. Diagnosis requires hypotonic hyponatraemia, inappropriately concentrated urine and exclusion of adrenal, thyroid, renal and volume-related causes. Management depends on cause and severity: treat the underlying cause, restrict fluid in many chronic/stable cases, consider increased solute or specialist-directed therapies where appropriate, and use carefully monitored hypertonic saline for severe neurological symptoms. Avoid overly rapid correction because of the risk of osmotic demyelination.\n\n**(ii) Gigantism**\nGigantism is excessive linear growth caused by growth-hormone excess before epiphyseal growth plates close. It is most often due to a GH-secreting pituitary somatotroph adenoma, although other causes are possible. GH stimulates hepatic and tissue IGF-1 production, which promotes growth of long bones and soft tissues. Features include excessive height velocity, very tall stature, enlarged hands and feet, coarse facial features, headaches or visual-field defects from a pituitary mass, and possible glucose intolerance or other pituitary dysfunction. Investigations include age-adjusted serum IGF-1, failure of GH suppression during an oral glucose test and pituitary MRI. Treatment is directed at the cause and may include transsphenoidal surgery, somatostatin-receptor ligands, GH-receptor antagonism or radiotherapy in selected cases.\n\n**(iii) Congenital adrenal hyperplasia (CAH)**\nCAH is a group of autosomal-recessive disorders of adrenal steroid biosynthesis. 21-hydroxylase deficiency is the commonest form. Reduced cortisol synthesis removes negative feedback on ACTH, causing ACTH elevation, adrenal hyperplasia and accumulation of steroid precursors that are diverted into androgen synthesis. In classic salt-wasting disease, aldosterone synthesis is also impaired, causing salt loss, dehydration, hyponatraemia, hyperkalaemia and potentially life-threatening adrenal crisis. Androgen excess can cause virilisation of external genitalia in affected 46,XX newborns and early rapid growth/precocious pseudopuberty in children. Diagnosis uses clinical assessment and steroid measurements (commonly 17-hydroxyprogesterone), with electrolytes and renin assessment where indicated. Management includes glucocorticoid replacement to replace cortisol and suppress excess ACTH; mineralocorticoid and salt supplementation are needed in salt-wasting forms. Acute adrenal crisis requires urgent emergency treatment.",
      "rubric":"For SIADH: explains inappropriate ADH action, water retention, hypotonic hyponatraemia, concentrated urine, causes/features and safe management including cautious sodium correction. For gigantism: identifies GH excess before epiphyseal closure, GH/IGF-1 mechanism, clinical features, investigation and treatment. For CAH: explains inherited steroidogenic enzyme deficiency (especially 21-hydroxylase), low cortisol/raised ACTH, androgen excess and possible aldosterone deficiency, clinical/biochemical features and replacement treatment.",
      "mcqs":[
        {"question":"The characteristic biochemical pattern in SIADH is:","options":["Hypernatraemia with dilute urine","Hypotonic hyponatraemia with inappropriately concentrated urine","Hyperkalaemia with metabolic alkalosis only","High plasma osmolality with dilute urine"],"answer_index":1,"explanation":"Excess ADH action retains water, lowering plasma sodium and osmolality while urine remains inappropriately concentrated."},
        {"question":"Gigantism results from excessive growth hormone secretion:","options":["After epiphyseal closure","Before epiphyseal closure","Only during fetal life","Only after menopause"],"answer_index":1,"explanation":"GH excess before growth-plate closure causes excessive linear growth; after closure it causes acromegaly."}
      ],
      "tf":[
        {"statement":"SIADH commonly causes dilutional hyponatraemia.","answer":true,"explanation":"Excess ADH-mediated water retention dilutes plasma sodium."},
        {"statement":"Gigantism is caused by growth hormone excess after complete epiphyseal closure.","answer":false,"explanation":"GH excess before epiphyseal closure causes gigantism; after closure it causes acromegaly."},
        {"statement":"21-hydroxylase deficiency can cause congenital adrenal hyperplasia with androgen excess.","answer":true,"explanation":"Impaired cortisol synthesis raises ACTH and diverts precursors toward androgen production."}
      ]
    }
  ]$payload$::jsonb) as p(n integer,answer text,rubric text,mcqs jsonb,tf jsonb)
),
targets as (
  select i.id,i.sort_order,p.answer,p.rubric,p.mcqs,p.tf
  from payload p
  join public.library_collections c on c.source_reference='FUHSO-PHYS-INC-2024-10-04-U21-DOC-102'
  join public.library_items i on i.collection_id=c.id and i.sort_order=p.n
),
answers as (
  insert into public.library_answers(item_id,answer_kind,body,source_attribution,author_label,status)
  select id,'proposed_model',answer,
    'AI-authored educational draft based on standard physiology teaching; not supplied by FUHSO and not an official answer key.',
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
  where not exists(
    select 1 from public.library_derivatives d
    where d.source_item_id=t.id and d.derivative_format='mcq'
      and d.content->>'question'=m.value->>'question'
  )
  returning id
),
tfs as (
  insert into public.library_derivatives(source_item_id,derivative_format,content,generation_method,provenance_notes,review_status)
  select t.id,'true_false',jsonb_build_object('question','Question '||t.sort_order||' · practice set 1','statements',t.tf),
    'AI-authored derivative from source item',
    'Three provisional true/false statements; not copied from the source paper. Faculty review required before approval or release.','draft'
  from targets t
  where not exists(
    select 1 from public.library_derivatives d
    where d.source_item_id=t.id and d.derivative_format='true_false'
      and d.content->>'question'='Question '||t.sort_order||' · practice set 1'
  )
  returning id
)
select (select count(*) from answers) as proposed_answers_inserted,
       (select count(*) from rubrics) as rubrics_inserted,
       (select count(*) from mcqs) as mcq_derivatives_inserted,
       (select count(*) from tfs) as tf_sets_inserted;

do $$
declare a integer; r integer; m integer; t integer;
begin
  select count(*) into a from public.library_answers x
  join public.library_items i on i.id=x.item_id
  join public.library_collections c on c.id=i.collection_id
  where c.source_reference='FUHSO-PHYS-INC-2024-10-04-U21-DOC-102'
    and x.answer_kind='proposed_model' and x.status='draft';
  select count(*) into r from public.library_rubric_criteria x
  join public.library_items i on i.id=x.item_id
  join public.library_collections c on c.id=i.collection_id
  where c.source_reference='FUHSO-PHYS-INC-2024-10-04-U21-DOC-102' and x.status='draft';
  select count(*) into m from public.library_derivatives x
  join public.library_items i on i.id=x.source_item_id
  join public.library_collections c on c.id=i.collection_id
  where c.source_reference='FUHSO-PHYS-INC-2024-10-04-U21-DOC-102'
    and x.derivative_format='mcq' and x.review_status='draft';
  select count(*) into t from public.library_derivatives x
  join public.library_items i on i.id=x.source_item_id
  join public.library_collections c on c.id=i.collection_id
  where c.source_reference='FUHSO-PHYS-INC-2024-10-04-U21-DOC-102'
    and x.derivative_format='true_false' and x.review_status='draft';
  if a<>4 or r<>4 or m<>8 or t<>4 then
    raise exception 'DOC-102 enrichment check failed: answers %, rubrics %, MCQs %, T/F sets %; expected 4,4,8,4.',a,r,m,t;
  end if;
end $$;

commit;

-- Collection and per-question verification.
select c.source_reference,c.title,c.status,c.rights_status,
  count(distinct i.id) as source_questions,
  count(distinct a.id) filter(where a.answer_kind='proposed_model' and a.status='draft') as proposed_answers,
  count(distinct rc.id) filter(where rc.status='draft') as rubric_criteria,
  count(distinct d.id) filter(where d.derivative_format='mcq' and d.review_status='draft') as mcq_derivatives,
  count(distinct d.id) filter(where d.derivative_format='true_false' and d.review_status='draft') as tf_sets
from public.library_collections c
left join public.library_items i on i.collection_id=c.id
left join public.library_answers a on a.item_id=i.id
left join public.library_rubric_criteria rc on rc.item_id=i.id
left join public.library_derivatives d on d.source_item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-10-04-U21-DOC-102'
group by c.id,c.source_reference,c.title,c.status,c.rights_status;

select i.sort_order,i.source_item_label,
  count(distinct a.id) filter(where a.answer_kind='proposed_model' and a.status='draft') as proposed_answers,
  count(distinct rc.id) filter(where rc.status='draft') as rubric_criteria,
  count(distinct d.id) filter(where d.derivative_format='mcq' and d.review_status='draft') as mcqs,
  count(distinct d.id) filter(where d.derivative_format='true_false' and d.review_status='draft') as tf_sets
from public.library_collections c
join public.library_items i on i.collection_id=c.id
left join public.library_answers a on a.item_id=i.id
left join public.library_rubric_criteria rc on rc.item_id=i.id
left join public.library_derivatives d on d.source_item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-10-04-U21-DOC-102'
group by i.id,i.sort_order,i.source_item_label
order by i.sort_order;
