-- FUHSO BCHM301 U22 nucleic-acids review pack. Five source items.
-- Provisional AI study aids, not official answers. No marks assigned: none shown in source.
-- All additions remain draft; source collection rights remain pending.
begin;
do $$
declare cid uuid; n integer;
begin
 select id into cid from public.library_collections where source_reference='FUHSO-BCHM-INC-UNDATED-U22-BCHM301-2024-2025' and status='draft' and rights_status='pending';
 if cid is null then raise exception 'Draft/pending BCHM301 source collection not found.'; end if;
 if exists(select 1 from public.library_answers a join public.library_items i on i.id=a.item_id where i.collection_id=cid and a.answer_kind='proposed_model')
 or exists(select 1 from public.library_derivatives d join public.library_items i on i.id=d.source_item_id where i.collection_id=cid)
 then raise exception 'Review content already exists; no changes made.'; end if;

 insert into public.library_answers(item_id,answer_kind,body,source_attribution,author_label,status)
 select i.id,'proposed_model',v.body,'dxdrill-review:FUHSO-BCHM-INC-UNDATED-U22-BCHM301-2024-2025:v1','AI-authored provisional answer · not official','draft'
 from public.library_items i join (values
 (1,$a1$The central dogma describes the usual flow of sequence information: DNA replication (DNA→DNA), transcription (DNA→RNA) and translation (mRNA→polypeptide). Replication is semiconservative. Helicase unwinds DNA; topoisomerases relieve torsion; single-strand binding proteins stabilise templates; primase lays RNA primers; DNA polymerases extend 5′→3′. The leading strand is continuous and the lagging strand is synthesised as Okazaki fragments; primers are replaced and ligase seals nicks. Proofreading and repair maintain fidelity.

Transcription uses one DNA strand as template. RNA polymerase recognises a promoter, initiates without a primer, elongates RNA 5′→3′ and terminates. Eukaryotic pre-mRNA is capped, spliced and polyadenylated. Translation occurs on ribosomes: aminoacyl-tRNA synthetases charge tRNAs; initiation establishes the reading frame (usually AUG); elongation matches codons with anticodons and forms peptide bonds; release factors recognise stop codons. The polypeptide folds and may be modified or targeted.

Reverse transcription is RNA→DNA, as in retroviruses such as HIV; telomerase is a specialised reverse transcriptase. RNA-dependent RNA polymerases replicate many RNA viral genomes. Clinical applications include PCR/sequencing, RT-PCR, molecular diagnosis, carrier testing, recombinant protein production, gene therapy and antiviral drugs targeting reverse transcriptase or other viral enzymes.$a1$),
 (2,$a2$)IMP is the branch point for de novo AMP and GMP synthesis. For AMP, adenylosuccinate synthetase combines IMP with aspartate using GTP to form adenylosuccinate; adenylosuccinate lyase releases fumarate and forms AMP. Aspartate supplies the amino nitrogen. For GMP, IMP dehydrogenase oxidises IMP to XMP, producing NADH; GMP synthetase uses glutamine as nitrogen donor and ATP (ATP→AMP + PPi) to form GMP.

The branches differ in nitrogen donor and energy input: AMP synthesis uses aspartate and GTP, whereas GMP synthesis uses glutamine and ATP and passes through XMP. Reciprocal use of GTP for AMP and ATP for GMP helps balance nucleotide pools. AMP feedback-inhibits adenylosuccinate synthetase; GMP inhibits IMP dehydrogenase. PRPP availability, salvage pathways and nucleotide demand also regulate pool size.$a2$),
 (3,$a3$)Gene therapy treats or prevents disease by adding, removing, replacing or modifying genetic material in a patient's cells. Objectives include restoring a missing protein, correcting or silencing a pathogenic gene, or introducing a therapeutic function.

Somatic therapy targets non-reproductive cells; changes are intended for the treated person and are not inherited. Germline modification targets gametes, zygotes or embryos and could pass to descendants; it raises major ethical and safety concerns and is not routine accepted clinical care.

Delivery may be in vivo (directly to the patient) or ex vivo (cells are collected, modified and tested, then returned). Viral vectors include modified AAV, adenovirus and lentivirus; they differ in payload, integration, tissue tropism and immunogenicity. Non-viral methods include lipid nanoparticles, plasmid DNA and electroporation. Limitations include immune reactions, off-target editing, insertional mutagenesis, limited expression, delivery barriers, cost and manufacturing complexity. Germline approaches additionally raise concerns about future generations' consent, equity and irreversible inherited effects.$a3$),
 (4,$a4$)Purines arise from dietary nucleic acids, endogenous synthesis and turnover of cellular RNA/DNA. Humans lack functional uricase, so uric acid is the final purine degradation product.

AMP may be deaminated by AMP deaminase to IMP and then dephosphorylated to inosine; alternatively AMP becomes adenosine, which adenosine deaminase converts to inosine. Purine nucleoside phosphorylase converts inosine to hypoxanthine. Xanthine oxidoreductase converts hypoxanthine to xanthine and xanthine to uric acid. GMP is dephosphorylated to guanosine; purine nucleoside phosphorylase forms guanine; guanine deaminase forms xanthine, then uric acid.

Salvage enzymes such as HGPRT recycle hypoxanthine and guanine. Serum urate depends on production and renal/intestinal excretion; reduced renal excretion is a common cause of hyperuricaemia. Monosodium urate crystals cause gouty arthritis, tophi and sometimes renal stones. Tumour lysis can cause acute urate nephropathy. Allopurinol and febuxostat inhibit xanthine oxidase. Severe HGPRT deficiency causes Lesch–Nyhan syndrome; adenosine deaminase deficiency causes a form of severe combined immunodeficiency.$a4$),
 (5,$a5$)DNA contains deoxyribose and bases A/G/C/T and is usually a long double-stranded antiparallel helix. RNA contains ribose with a 2′-OH and bases A/G/C/U; it is usually single-stranded but folds into structures. The 2′-OH makes RNA more susceptible to alkaline hydrolysis. DNA is suited to stable long-term storage; RNA supports information transfer, decoding, catalysis and regulation.

DNA stores hereditary information, replicates and is transcribed. mRNA carries coding instructions to ribosomes; rRNA forms the structural and catalytic core of ribosomes; tRNA matches codons to amino acids; regulatory RNAs such as miRNA and siRNA influence gene expression. Some viruses use RNA as their genome. Nucleic acids underpin inheritance, cell growth, metabolism, signalling and protein synthesis. Mutation and recombination generate variation, while proofreading and DNA repair preserve genome integrity. Nucleic-acid analysis supports molecular diagnosis, pathogen detection and biotechnology.$a5$)
 ) v(ord,body) on v.ord=i.sort_order where i.collection_id=cid;
 get diagnostics n=row_count; if n<>5 then raise exception 'Expected five answers; got %.',n; end if;

 insert into public.library_rubric_criteria(item_id,sort_order,criterion,descriptor,marks,status)
 select i.id,r.ord,r.criterion,r.descriptor,null,'draft'
 from public.library_items i join (values
 (1,1,'Replication','Semiconservative mechanism, key enzymes, 5′→3′ synthesis, leading/lagging strands and primer/ligation.'),
 (1,2,'Transcription and translation','RNA polymerase and processing; ribosome, tRNA, codons, initiation, elongation and termination.'),
 (1,3,'Reverse transcription and clinical relevance','Accurate reverse-transcription examples and relevant clinical applications.'),
 (2,1,'IMP-to-AMP pathway','Adenylosuccinate synthetase, aspartate, GTP, adenylosuccinate lyase, fumarate and AMP.'),
 (2,2,'IMP-to-GMP pathway','IMP dehydrogenase, XMP, NADH, GMP synthetase, glutamine and ATP.'),
 (2,3,'Comparison and regulation','Energy/nitrogen differences, reciprocal nucleotide use and feedback regulation.'),
 (3,1,'Definition and objectives','Accurate definition and therapeutic objectives.'),
 (3,2,'Somatic versus germline','Target-cell distinction, heritability and implications.'),
 (3,3,'Delivery, limitations and ethics','In-vivo/ex-vivo and viral/non-viral methods; risks and safeguards.'),
 (4,1,'Purine sources and AMP degradation','Sources and correct enzyme sequence from AMP to urate.'),
 (4,2,'GMP degradation and regulation','Correct GMP-to-xanthine sequence; salvage and excretion.'),
 (4,3,'Clinical significance','Hyperuricaemia, gout, renal complications and relevant disorders/treatments.'),
 (5,1,'Structural comparison','Sugar, bases, strand organisation and stability.'),
 (5,2,'Molecular functions','Roles of DNA, mRNA, rRNA, tRNA and regulatory RNA.'),
 (5,3,'Cellular and hereditary importance','Replication, expression, inheritance, variation, repair and applications.')
 ) r(qord,ord,criterion,descriptor) on r.qord=i.sort_order where i.collection_id=cid;

 insert into public.library_derivatives(source_item_id,derivative_format,content,generation_method,provenance_notes,review_status)
 select i.id,'mcq',v.content,'AI-authored from source item','Provisional practice; review before approval.','draft'
 from public.library_items i join (values
 (1,$m1$ {"question":"Which enzyme synthesises DNA using an RNA template during retroviral replication?","options":["Reverse transcriptase","DNA ligase","RNA polymerase II","DNA gyrase"],"answer_index":0,"explanation":"Reverse transcriptase is an RNA-dependent DNA polymerase used by retroviruses."} $m1$::jsonb),
 (2,$m2$ {"question":"Which nucleotide supplies energy in the IMP-to-AMP branch?","options":["GTP","ATP","UTP","CTP"],"answer_index":0,"explanation":"Adenylosuccinate synthetase uses GTP to form adenylosuccinate."} $m2$::jsonb),
 (3,$m3$ {"question":"Which gene-therapy approach modifies a patient's cells outside the body before returning them?","options":["Ex-vivo","In-vivo","Germline transmission","Enzyme replacement"],"answer_index":0,"explanation":"Ex-vivo therapy involves cell collection, modification and reinfusion."} $m3$::jsonb),
 (4,$m4$ {"question":"Which enzyme catalyses hypoxanthine oxidation to xanthine?","options":["Xanthine oxidoreductase","Adenosine deaminase","HGPRT","Adenylosuccinate lyase"],"answer_index":0,"explanation":"Xanthine oxidoreductase catalyses hypoxanthine-to-xanthine and xanthine-to-urate."} $m4$::jsonb),
 (5,$m5$ {"question":"Which feature makes RNA more susceptible than DNA to alkaline hydrolysis?","options":["The 2′-hydroxyl group on ribose","The presence of thymine","Its usual double-stranded structure","The absence of phosphate"],"answer_index":0,"explanation":"The ribose 2′-OH can promote phosphodiester backbone cleavage under alkaline conditions."} $m5$::jsonb)
 ) v(ord,content) on v.ord=i.sort_order where i.collection_id=cid;

 insert into public.library_derivatives(source_item_id,derivative_format,content,generation_method,provenance_notes,review_status)
 select i.id,'true_false',v.content,'AI-authored from source item','Provisional practice; review before approval.','draft'
 from public.library_items i join (values
 (1,$f1$ {"question":"Central dogma and reverse transcription","statements":[{"text":"DNA replication is generally semiconservative.","answer":true,"explanation":"Each daughter duplex contains one parental and one new strand."},{"text":"RNA polymerase requires a pre-existing RNA primer to initiate transcription.","answer":false,"explanation":"RNA polymerase can initiate RNA synthesis de novo at a promoter."},{"text":"Retroviral reverse transcriptase makes DNA using viral RNA as template.","answer":true,"explanation":"This is RNA-dependent DNA synthesis."}]} $f1$::jsonb),
 (2,$f2$ {"question":"Purine synthesis from IMP","statements":[{"text":"The IMP-to-AMP branch uses GTP.","answer":true,"explanation":"Adenylosuccinate synthetase uses GTP."},{"text":"GMP synthesis proceeds through XMP.","answer":true,"explanation":"IMP dehydrogenase converts IMP to XMP."},{"text":"Glutamine supplies the amino nitrogen for AMP synthesis from IMP.","answer":false,"explanation":"Aspartate supplies the amino group in AMP synthesis."}]} $f2$::jsonb),
 (3,$f3$ {"question":"Gene therapy methods","statements":[{"text":"Somatic gene therapy is not intended to pass changes to offspring.","answer":true,"explanation":"It targets non-reproductive cells."},{"text":"Germline modification may transmit changes to future generations.","answer":true,"explanation":"Gametes or embryos can contribute inherited changes."},{"text":"All gene therapies require viral vectors.","answer":false,"explanation":"Non-viral delivery includes lipid nanoparticles and electroporation."}]} $f3$::jsonb),
 (4,$f4$ {"question":"Purine degradation","statements":[{"text":"Humans normally use uricase to convert uric acid to allantoin.","answer":false,"explanation":"Humans lack functional uricase."},{"text":"Xanthine oxidoreductase converts hypoxanthine to xanthine.","answer":true,"explanation":"It also converts xanthine to uric acid."},{"text":"Reduced renal urate excretion can cause hyperuricaemia.","answer":true,"explanation":"Under-excretion commonly contributes to elevated serum urate."}]} $f4$::jsonb),
 (5,$f5$ {"question":"DNA and RNA","statements":[{"text":"RNA contains ribose with a 2′-hydroxyl group.","answer":true,"explanation":"DNA contains 2-deoxyribose."},{"text":"RNA generally uses thymine instead of uracil.","answer":false,"explanation":"RNA generally uses uracil; DNA uses thymine."},{"text":"Transfer RNA helps match mRNA codons to amino acids.","answer":true,"explanation":"tRNA anticodons pair with codons and deliver attached amino acids."}]} $f5$::jsonb)
 ) v(ord,content) on v.ord=i.sort_order where i.collection_id=cid;

 select count(*) into n from public.library_answers a join public.library_items i on i.id=a.item_id where i.collection_id=cid and a.answer_kind='proposed_model' and a.status='draft';
 if n<>5 then raise exception 'Expected 5 draft answers; found %.',n; end if;
 select count(*) into n from public.library_rubric_criteria r join public.library_items i on i.id=r.item_id where i.collection_id=cid and r.status='draft';
 if n<>15 then raise exception 'Expected 15 draft rubric criteria; found %.',n; end if;
 select count(*) into n from public.library_derivatives d join public.library_items i on i.id=d.source_item_id where i.collection_id=cid and d.review_status='draft';
 if n<>10 then raise exception 'Expected 10 draft derivatives; found %.',n; end if;
end $$;
commit;
select c.source_reference,c.status,c.rights_status,count(distinct i.id) source_questions,
count(distinct a.id) provisional_answers,count(distinct r.id) rubric_criteria,
count(distinct d.id) draft_derivatives,
count(distinct d.id) filter(where d.derivative_format='mcq') mcqs,
count(distinct d.id) filter(where d.derivative_format='true_false') true_false_sets
from public.library_collections c join public.library_items i on i.collection_id=c.id
left join public.library_answers a on a.item_id=i.id and a.answer_kind='proposed_model'
left join public.library_rubric_criteria r on r.item_id=i.id
left join public.library_derivatives d on d.source_item_id=i.id
where c.source_reference='FUHSO-BCHM-INC-UNDATED-U22-BCHM301-2024-2025'
group by c.id,c.source_reference,c.status,c.rights_status;
