-- U20 Anatomy MB Part I: restructure the five provisional answers to mirror
-- the exact question/subpart labels in the scanned 27 July 2026 paper.
-- Draft-only content update. Does not publish, clear rights, or alter derivatives.
begin;

do $$
declare
  cid uuid;
  n integer;
  tag text := 'dxdrill-import:FUHSO-ANAT-MB-2026-07-27-U20:v1';
begin
  select id into cid
  from public.library_collections
  where source_reference = 'FUHSO-ANAT-MB-2026-07-27-U20'
    and title = 'U20 Pioneer Set · Anatomy MB Part I · 27 July 2026';

  if cid is null then
    raise exception 'Expected U20 Anatomy MB collection was not found; no changes made.';
  end if;

  select count(*) into n
  from public.library_answers a
  join public.library_items i on i.id = a.item_id
  where i.collection_id = cid
    and a.source_attribution = tag || ':answer'
    and a.answer_kind = 'proposed_model'
    and a.status = 'draft';

  if n <> 5 then
    raise exception 'Expected exactly five tagged draft proposed answers; found %. No changes made.', n;
  end if;

  update public.library_answers a
  set body = x.body
  from public.library_items i
  join (values
  ('Q1', $ans$**QUESTION 1 — PROVISIONAL MODEL ANSWER (not an official key)**

**A. Acute appendicitis**

**A.I. Anatomical explanation for the initial peri-umbilical pain**
The appendix is a midgut derivative. Its visceral afferent pain fibres travel with sympathetic pathways and enter the spinal cord around T10. The pain is therefore initially referred to the T10 dermatome, around the umbilicus.

**A.II. Anatomical explanation for the final right iliac fossa pain**
As inflammation progresses, the parietal peritoneum adjacent to the appendix becomes irritated. This peritoneum has somatic innervation, so the pain becomes sharper and is localized to the right iliac fossa.

**A.III. McBurney’s point and clinical significance**
McBurney’s point is classically at the junction of the lateral one-third and medial two-thirds of the line joining the right anterior superior iliac spine (ASIS) to the umbilicus. It is a surface landmark associated with maximal tenderness in many cases of acute appendicitis and is used to guide the gridiron incision. The appendix position varies, so tenderness is not invariably located there.

**A.IV. Nerve fibres responsible for visceral pain in appendicitis**
Visceral afferent pain fibres accompanying sympathetic fibres, with cell bodies in the dorsal root ganglia and entry mainly at T10, are responsible for the early referred pain.

**A.V. Layers traversed in a gridiron incision at McBurney’s point**
From superficial to deep:
1. Skin.
2. Superficial fascia (Camper’s fatty layer and Scarpa’s membranous layer).
3. External oblique aponeurosis (split in the direction of its fibres).
4. Internal oblique muscle (split in the direction of its fibres).
5. Transversus abdominis muscle (split in the direction of its fibres).
6. Transversalis fascia.
7. Extraperitoneal connective tissue/fat.
8. Parietal peritoneum.

**B. Five differences between jejunum and ileum**

| Feature | Jejunum | Ileum |
|---|---|---|
| Predominant location | Mainly upper left part of the infracolic compartment | Mainly lower right abdomen and pelvis |
| Wall and calibre | Thicker wall; wider lumen | Thinner wall; narrower lumen |
| Mucosal folds | Prominent plicae circulares | Folds become fewer and smaller distally |
| Arterial pattern | Longer vasa recta; fewer arterial arcades | Shorter vasa recta; more numerous arcades |
| Mesenteric fat and lymphoid tissue | Less mesenteric fat; fewer aggregated lymphoid nodules | More mesenteric fat; prominent Peyer’s patches |

**C. Anatomy of the vermiform appendix**

**C(a). Structure**
The vermiform appendix is a narrow, blind-ended tubular diverticulum arising from the posteromedial wall of the caecum, usually about 2 cm below the ileocaecal opening. The three taeniae coli converge at its base and help identify it during surgery. It has a lumen, mucosa with colonic-type crypts and abundant lymphoid tissue, submucosa, muscular wall and serosa. It is suspended by the mesoappendix.

**C(b). Positions**
Recognized positions include retrocaecal/retrocolic, pelvic, subcaecal, pre-ileal and post-ileal. Retrocaecal and pelvic positions are commonly encountered. The variable position influences the site and character of tenderness.

**C(c). Blood supply**
The appendicular artery usually arises from the ileocolic artery, a branch of the superior mesenteric artery, and runs in the mesoappendix. It is functionally an end artery, so thrombosis or obstruction can compromise the appendix. Venous drainage follows the appendicular/ileocolic veins to the superior mesenteric and portal venous systems.

**C(d). Histology**
The mucosa resembles that of the large intestine, with crypts of Lieberkühn and goblet cells but no villi. Lymphoid follicles are abundant in the lamina propria and submucosa. The wall has inner circular and outer longitudinal muscle; the outer longitudinal layer is continuous rather than gathered into the three taeniae of the caecum.

**C(e). Applied anatomy**
Obstruction of the lumen may lead to acute appendicitis. Early visceral pain is often periumbilical, later becoming localized to the right iliac fossa when parietal peritoneum is involved. Complications include gangrene, perforation, localized abscess and generalized peritonitis. The variable position can produce atypical symptoms and signs.$ans$),
  ('Q2', $ans$**QUESTION 2 — PROVISIONAL MODEL ANSWER (not an official key)**

**A. Head injury and skull landmarks**

**A.I. Part of the skull most likely to be fractured**
The pterion is the likely site. It is the relatively thin area on the lateral side of the skull where the frontal, parietal, squamous temporal and greater wing of sphenoid bones meet.

**A.II. Clinical significance of the pterion**
The anterior division of the middle meningeal artery runs deep to the pterion. A fracture here may tear the artery and cause an extradural (epidural) haematoma. The pterion is therefore an important surgical and clinical landmark.

**A.III. Likely intracranial collection and CT features**
The lucid interval followed by deterioration after head trauma is characteristic of an extradural haematoma. On CT it classically appears as a hyperdense, biconvex (lens-shaped) extra-axial collection. It is limited by cranial sutures because the periosteal dura is firmly attached there. The clinical pattern is suggestive, not by itself diagnostic.

**A.IV. Five sphenoid foramina and the structures transmitted**
The printed question says “sphenoid temporal bone”; this wording is anatomically ambiguous. The following are five foramina of the sphenoid bone, presented as the likely intended interpretation:

| Foramen/opening | Structures transmitted |
|---|---|
| Optic canal | Optic nerve (CN II), ophthalmic artery and accompanying sympathetic fibres |
| Superior orbital fissure | Oculomotor (CN III), trochlear (CN IV), ophthalmic division of trigeminal (CN V1), abducens (CN VI), superior ophthalmic vein |
| Foramen rotundum | Maxillary division of trigeminal (CN V2) |
| Foramen ovale | Mandibular division of trigeminal (CN V3), lesser petrosal nerve (variable), accessory meningeal artery and emissary vein |
| Foramen spinosum | Middle meningeal artery and vein; meningeal branch of V3 (nervus spinosus) |

**A.V. Asterion and its applied anatomy**
Asterion is the craniometric point where the parietal, occipital and mastoid part of the temporal bones meet. It lies near the junction of the transverse and sigmoid dural venous sinuses. It is used as a surface landmark in posterolateral cranial approaches; the underlying venous sinus must be considered to avoid injury.

**B. Blocked fallopian tubes**

**B.I. Recommended assisted reproductive technique**
In vitro fertilization (IVF) is appropriate because fertilization can occur outside the body, bypassing the blocked uterine tubes, followed by transfer of an embryo into the uterus.

**B.II. Procedures involved in IVF**
1. Ovarian stimulation with monitoring of follicular development.
2. Triggering final oocyte maturation when appropriate.
3. Retrieval of oocytes.
4. Collection and preparation of sperm.
5. Fertilization in the laboratory (conventional IVF or intracytoplasmic sperm injection where indicated).
6. Culture and assessment of embryos.
7. Transfer of a selected embryo into the uterine cavity.
8. Luteal support and subsequent pregnancy testing.

**B.III. Contrast radiological investigation likely used**
Hysterosalpingography (HSG): contrast is introduced through the cervix to outline the uterine cavity and fallopian tubes; tubal patency is assessed by whether contrast passes through and spills into the peritoneal cavity.

**B.IV. Main outcomes of fertilization**
Fertilization restores the diploid chromosome number, combines maternal and paternal genetic material, determines the chromosomal sex, activates the oocyte and completes meiosis II, and produces a zygote that begins cleavage.

**C. Genotype frequencies**

**C.I. Percentage frequency of allele S**
The question gives 15 SS individuals out of 95. The allele frequency cannot be calculated from SS alone without an assumption about the population. If Hardy–Weinberg equilibrium is assumed, then q² = 15/95 = 0.1578947; q = √0.1578947 = 0.39736. Therefore, allele S frequency = **39.74%**.

**C.II. Percentage frequency of allele A**
Under the same Hardy–Weinberg assumption, p = 1 − q = 1 − 0.39736 = 0.60264. Therefore, allele A frequency = **60.26%**.

**C.III. Number of students belonging to AA**
Expected AA frequency = p² = (0.60264)². Expected number = p² × 95 = **34.50 students** (approximately 34 or 35 in a whole-person count).

**C.IV. Number of students belonging to AS**
Expected AS frequency = 2pq = 2 × 0.60264 × 0.39736. Expected number = 2pq × 95 = **45.49 students** (approximately 45 or 46 in a whole-person count).

*Important qualification for C:* Hardy–Weinberg equilibrium is not stated in the printed question. The numerical answers above are conditional expected values under that assumption; the exact observed numbers of AA and AS cannot be determined from the number of SS students alone.

**D. Four events that characterize midgut embryology**
1. **Physiological herniation:** rapid growth of the midgut and liver causes the intestinal loop to temporarily herniate into the extra-embryonic coelom within the umbilical cord, around the sixth week.
2. **Rotation:** the midgut loop rotates a total of about 270° counter-clockwise around the axis of the superior mesenteric artery, described from the ventral aspect.
3. **Return to the abdominal cavity:** the intestinal loops return around the tenth week as the abdominal cavity enlarges; the small intestine generally returns first, followed by the large intestine.
4. **Fixation and caecal descent:** the caecum initially lies high beneath the liver and descends to the right iliac fossa; parts of the mesentery become secondarily retroperitoneal while the mobile portions retain mesenteries.$ans$),
  ('Q3', $ans$**QUESTION 3 — PROVISIONAL MODEL ANSWER (not an official key)**

**A. Myocardial infarction**

**A.I. Two possible sites where pain may be felt**
Examples include the left shoulder/medial aspect of the left arm, neck, jaw, back or epigastrium. Any two appropriate sites answer the question.

**A.II. Applied anatomy behind the referred pain**
Visceral pain afferents from the heart travel with sympathetic fibres and enter spinal cord segments mainly T1–T5. These afferents converge on spinal neurons that also receive somatic input from corresponding dermatomes. The brain may therefore interpret cardiac pain as arising from the chest wall or upper limb in those dermatomes (referred pain).

**A.III. Vessel most commonly involved**
The left anterior descending (LAD), or anterior interventricular, branch of the left coronary artery is a common vessel involved in myocardial infarction, particularly anterior-wall infarction. The vignette does not specify the infarct territory, so LAD should not be treated as certain for this individual.

**A.IV. Two possible sources of grafts for bypass surgery**
- Great saphenous vein.
- Internal thoracic (internal mammary) artery.
The radial artery is another possible graft.

**A.V. Meaning of “widow-maker”**
The term commonly refers to a critical obstruction of the proximal LAD, which can jeopardize a large area of myocardium and cause a life-threatening anterior myocardial infarction. It is a colloquial term rather than a precise diagnostic label.

**B. Connective tissue, cells and blood–brain barrier**

**B.I. Classification of connective tissues**
A commonly used broad classification is:
1. Embryonic connective tissue: mesenchyme and mucous connective tissue.
2. Connective tissue proper:
   - Loose: areolar, adipose and reticular.
   - Dense: dense regular, dense irregular and elastic.
3. Supporting connective tissue: cartilage and bone.
4. Fluid connective tissue: blood and lymph.

**B.II. Four connective tissue cells and their functions**

| Cell | Main function |
|---|---|
| Fibroblast | Synthesizes collagen, elastic/reticular fibres and ground substance |
| Macrophage (histiocyte) | Phagocytosis and antigen presentation |
| Mast cell | Releases histamine and other inflammatory mediators |
| Plasma cell | Produces antibodies (immunoglobulins) |

**B.III. Kupffer cells**
Kupffer cells are resident macrophages located on the luminal surface of hepatic sinusoids. They phagocytose microorganisms, aged cellular material and debris arriving in portal blood and contribute to immune surveillance in the liver.

**B.IV. Short notes on the blood–brain barrier**
The blood–brain barrier (BBB) is a selective interface between circulating blood and the brain extracellular environment. Its principal structural basis is the tight junctions between non-fenestrated cerebral capillary endothelial cells, supported by a basement membrane, pericytes and astrocytic end-feet. It restricts entry of many substances while allowing regulated transport of oxygen, carbon dioxide, glucose and other required molecules. It helps maintain a stable environment for neuronal function. Lipid-soluble substances cross more readily than many polar substances; glucose uses specific transporters.

**C. Haemorrhagic stroke**

**C.I. Major cortical brain areas likely affected**
Right-sided hemiplegia suggests involvement of the left corticospinal motor pathway above the pyramidal decussation, particularly the left primary motor cortex (precentral gyrus) or adjacent descending fibres. The face/arm/leg representation depends on the precise lesion site. “Altered voice” is not specific enough to identify a cortical area: it should be clarified whether the patient has dysarthria (motor speech impairment) or aphasia (language impairment). If aphasia is present in this right-handed patient, the dominant (usually left) language hemisphere may be involved.

**C.II. Vessel most likely involved and two branches**
The middle cerebral artery (MCA) is a plausible vessel if the cortical deficits involve the lateral cerebral hemisphere, but the vignette does not provide enough detail to identify one vessel with certainty. Two examples of MCA branches are its superior and inferior cortical divisions; the lenticulostriate arteries are deep perforating branches.

**C.III. Bitemporal hemianopia**
Bitemporal hemianopia is loss of the temporal (outer) half of the visual field in both eyes. It usually results from compression or damage to the crossing nasal retinal fibres in the central optic chiasm.

**C.IV. Arterial circle of Willis**

**Introduction:** The arterial circle of Willis is an anastomotic arterial ring at the base of the brain that links the internal carotid (anterior) and vertebrobasilar (posterior) circulations.

**Formation:** It is formed by the right and left anterior cerebral arteries joined by the anterior communicating artery; the terminal portions of the internal carotid arteries; the right and left posterior communicating arteries; and the right and left posterior cerebral arteries.

**Branches:** The named vessels forming the ring give off central perforating and cortical branches. The middle cerebral arteries arise from the internal carotid arteries but are not components of the circle itself.

**Clinical significance:** The communicating arteries can provide collateral routes if a major contributing artery is narrowed or occluded, although the adequacy of collateral flow varies. The arterial junctions are common sites of saccular (berry) aneurysms; rupture may cause subarachnoid haemorrhage.$ans$),
  ('Q4', $ans$**QUESTION 4 — PROVISIONAL MODEL ANSWER (not an official key)**

**A. Layers of the scalp and clinical importance**
The five layers are remembered by the mnemonic SCALP:

1. **S — Skin:** contains hair follicles, sebaceous and sweat glands; it is thick and richly supplied with blood.
2. **C — Dense connective tissue:** contains fibrous septa that tether vessels open. Scalp wounds may therefore bleed profusely because cut vessels cannot readily retract.
3. **A — Aponeurosis (galea aponeurotica):** connects frontalis and occipitalis. A wound that cuts through this layer may gape because of the pull of these muscles.
4. **L — Loose areolar tissue:** permits movement of the superficial layers over the pericranium. It is the “danger area” because emissary veins traverse it and can provide a route for infection to reach intracranial venous sinuses; blood or pus can also spread widely in this plane.
5. **P — Pericranium:** the periosteum covering the outer skull. It is relatively loosely attached over the bones but firmly attached at sutures; a subperiosteal collection is therefore limited by suture lines.

**B. Pharyngeal pouches and adult derivatives; embryological basis of pharyngeal fistula**

| Pharyngeal pouch | Main adult derivatives |
|---|---|
| First | Tubotympanic recess: auditory (pharyngotympanic) tube and tympanic cavity/middle ear |
| Second | Epithelium and crypts of the palatine tonsil |
| Third | Dorsal wing: inferior parathyroid glands; ventral wing: thymus |
| Fourth | Dorsal wing: superior parathyroid glands; ventral contribution to the ultimobranchial body, incorporated into the thyroid (parafollicular C cells) |

Some teaching schemes describe a rudimentary fifth pouch or include it with the fourth; follow the terminology used by the course where specified.

**Embryological basis of pharyngeal fistula:** A persistent abnormal communication can result when the normal obliteration/remodelling of the pharyngeal clefts and cervical sinus is incomplete. A complete branchial fistula may connect the skin of the lateral neck with the pharynx; an incomplete anomaly may present as an external or internal sinus. The classic second-arch tract passes along the anterior border of sternocleidomastoid toward the tonsillar region.

**C. Tracheoesophageal fistula**

**Introduction/Definition:** A tracheoesophageal fistula (TEF) is an abnormal congenital communication between the trachea and oesophagus. It commonly occurs with oesophageal atresia, in which part of the oesophagus ends blindly.

**Embryology:** The respiratory diverticulum develops from the ventral wall of the foregut. Tracheoesophageal folds develop and fuse to form the tracheoesophageal septum, separating the ventral laryngotracheal tube from the dorsal oesophagus. Abnormal development or separation can produce oesophageal atresia and/or a fistulous connection.

**Types:** The commonest pattern is oesophageal atresia with a distal TEF. Other patterns include pure oesophageal atresia without fistula, H-type fistula without atresia, atresia with a proximal fistula, and atresia with both proximal and distal fistulae.

**Applied anatomy:** Affected newborns may have excessive salivation, choking, coughing or cyanosis during feeding and aspiration pneumonitis. A nasogastric tube may fail to pass into the stomach in oesophageal atresia. A distal fistula may allow air into the stomach and cause abdominal distension. Feeding is withheld, the airway and aspiration risk are managed, and definitive surgical correction is undertaken.$ans$),
  ('Q5', $ans$**QUESTION 5 — PROVISIONAL MODEL ANSWER (not an official key)**

**A. Brief anatomical bases**

**A.I. Inability to extend the hand at the wrist after using axillary crutches**
Prolonged pressure in the axilla can compress the radial nerve against the humerus, producing a radial neuropathy. The radial nerve supplies the wrist and finger extensors; injury may therefore cause wrist drop and impaired finger extension.

**A.II. Giving an intragluteal injection in the upper outer quadrant**
The upper outer (superolateral) quadrant is selected to reduce the risk of injuring the sciatic nerve and major gluteal vessels, which are more vulnerable in the lower and medial parts of the buttock. Correct site selection and technique remain important.

**A.III. Using a radial incision to drain a breast abscess**
Breast lobules and their lactiferous ducts are arranged in a generally radial direction toward the nipple. A radial incision follows this arrangement and helps avoid cutting across multiple ducts, reducing the risk of duct injury.

**A.IV. Tenosynovitis of the thumb spreads to the distal forearm**
The tendon sheath of flexor pollicis longus is continuous proximally with the radial bursa. The radial and ulnar bursae may communicate through the common flexor synovial space/carpal tunnel, allowing infection or inflammation to spread into the wrist and distal forearm.

**A.V. Screws having right-hand threads**
A right-hand threaded screw advances when turned clockwise (viewed from the screw head) and is loosened by turning anticlockwise. The usual explanation relates to the predominance of right-handed use and the mechanics of applying supination to tighten and pronation to loosen; the anatomical principle is the direction of rotation and the screw-thread helix.

**B. Brachial plexus**

**B.I. Two branches from each listed segment**

| Segment | Two branches |
|---|---|
| Roots | Dorsal scapular nerve; long thoracic nerve |
| Trunks | Suprascapular nerve; nerve to subclavius |
| Medial cord | Medial pectoral nerve; medial cutaneous nerve of arm (medial brachial cutaneous nerve) |
| Lateral cord | Lateral pectoral nerve; musculocutaneous nerve |
| Posterior cord | Upper subscapular nerve; thoracodorsal nerve |

Other valid branches may be accepted where appropriate. For example, the medial cord also gives the medial cutaneous nerve of forearm; the posterior cord also gives lower subscapular, axillary and radial nerves.

**B.II. Five differences between Erb’s palsy and Klumpke paralysis**

| Feature | Erb’s palsy | Klumpke paralysis |
|---|---|---|
| Main plexus region | Upper trunk | Lower trunk |
| Roots mainly involved | C5–C6 | C8–T1 |
| Typical mechanism | Excessive separation of head and shoulder, e.g. birth traction | Excessive upward traction on the upper limb, e.g. grasping during a fall or difficult delivery |
| Main motor deficit | Weak shoulder abduction/lateral rotation and elbow flexion | Weak intrinsic hand muscles and finger movements |
| Typical posture/sign | “Waiter’s tip” posture | Clawing of the hand may occur; sensory loss along medial forearm/hand |
| Possible associated feature | Sensory loss over lateral upper limb | Horner syndrome may occur if T1 sympathetic fibres are affected |

**C. Anatomy of the adult female breast**

**Situation/Location:** The breast lies in the superficial fascia of the anterior thoracic wall, usually extending vertically from the second to the sixth ribs and horizontally from the lateral border of the sternum toward the midaxillary line. The axillary tail extends superolaterally into the axilla. The retromammary space separates the breast from the deep pectoral fascia and permits some movement.

**Structure:** The gland is composed of approximately 15–20 lobes, each subdivided into lobules. Lactiferous ducts convey milk toward the nipple. Fibrous suspensory ligaments (Cooper’s ligaments) support the breast and extend toward the skin. The nipple is surrounded by the pigmented areola, which contains smooth muscle and areolar glands. Adipose tissue contributes substantially to breast size and contour.

**Blood supply:** Arterial supply is chiefly from perforating branches of the internal thoracic artery, lateral thoracic artery, pectoral branches of the thoracoacromial artery and posterior intercostal arteries. Venous drainage generally follows the arteries and communicates with the axillary and internal thoracic venous systems; posterior intercostal connections are clinically relevant.

**Lymphatic drainage:** Most lymph (often quoted as about 75%) drains to axillary nodes, especially the anterior/pectoral group, then to central and apical nodes. Medial parts drain to parasternal (internal thoracic) nodes; some lymph may cross to the opposite breast. Posterior routes may reach intercostal nodes.

**Clinical anatomy:** Breast carcinoma may spread through lymphatics to axillary and parasternal nodes. Infiltration of suspensory ligaments may cause skin dimpling; obstruction of dermal lymphatics may cause peau d’orange; involvement of ducts or supporting tissue may cause nipple retraction or fixation. The retromammary space and pectoral fascia are relevant when assessing fixation to the chest wall. Mastitis and breast abscess are also important clinical conditions.$ans$)
  ) as x(label,body) on x.label = i.source_item_label
  where i.collection_id = cid
    and a.item_id = i.id
    and a.source_attribution = tag || ':answer'
    and a.answer_kind = 'proposed_model'
    and a.status = 'draft';

  get diagnostics n = row_count;
  if n <> 5 then
    raise exception 'Updated % answers; expected exactly five. Transaction rolled back.', n;
  end if;
end $$;

commit;

-- Verification: should return exactly five rows, all still draft.
select i.source_item_label, a.answer_kind, a.status,
       a.author_label, length(a.body) as answer_characters
from public.library_answers a
join public.library_items i on i.id = a.item_id
join public.library_collections c on c.id = i.collection_id
where c.source_reference = 'FUHSO-ANAT-MB-2026-07-27-U20'
  and a.source_attribution = 'dxdrill-import:FUHSO-ANAT-MB-2026-07-27-U20:v1:answer'
order by i.source_item_label;
