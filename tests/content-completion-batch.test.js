"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const root = path.resolve(__dirname, "..");
const data = path.join(root, "data");
const manifest = JSON.parse(fs.readFileSync(path.join(data, "manifest.json"), "utf8"));
const topics = [
  "sh-cardiovascular-system",
  "sh-respiratory-system",
  "sh-digestive-system",
  "sh-urinary-system",
  "sh-endocrine-system",
  "se-musculoskeletal-system-and-ossification",
  "se-digestive-system",
  "se-genitourinary-system",
  "se-nervous-system-and-endocrine-glands",
  "ra-musculoskeletal-system"
];

function json(file) {
  return JSON.parse(fs.readFileSync(file, "utf8"));
}

test("systemic histology MCQ and term banks are registered and structurally complete", () => {
  for (const topic of topics) {
    assert.ok(manifest.questions.includes(topic), "MCQ bank not registered: " + topic);
    assert.ok(manifest.terms.includes("terms-" + topic), "term bank not registered: " + topic);

    const mcq = json(path.join(data, "questions", topic + ".json"));
    assert.equal(mcq.topic, topic);
    const expanded = ["sh-cardiovascular-system", "sh-respiratory-system", "sh-digestive-system", "sh-urinary-system", "sh-endocrine-system", "se-musculoskeletal-system-and-ossification", "se-digestive-system", "se-genitourinary-system", "se-nervous-system-and-endocrine-glands", "ra-musculoskeletal-system"].includes(topic);
    if (expanded) assert.ok(mcq.questions.length >= 25, "expanded topic must have at least 25 MCQs: " + topic);
    else assert.ok(mcq.questions.length >= 8, "topic bank should retain at least eight MCQs");

    const answerDistribution = [0, 1, 2, 3].map(index =>
      mcq.questions.filter(q => q.answer === index).length);
    if (expanded) {
      assert.ok(Math.max(...answerDistribution) - Math.min(...answerDistribution) <= 1,
        "expanded banks should balance answer keys across option positions: " + topic);
    } else {
      assert.deepEqual(answerDistribution, [2, 2, 2, 2],
        "starter banks should balance answer keys across option positions: " + topic);
    }

    for (const q of mcq.questions) {
      assert.equal(q.type, "mcq");
      assert.ok(q.id && q.q && q.explain);
      assert.equal(q.options.length, 4);
      assert.ok(Number.isInteger(q.answer) && q.answer >= 0 && q.answer < 4);
      assert.ok(q.verified !== true, "new generated content must not be marked verified");
      assert.ok(q.open && typeof q.open.q === "string");
      assert.ok(Array.isArray(q.open.accept) && q.open.accept.length >= (expanded ? 1 : 2) && q.open.accept.length <= 5);
    }

    const terms = json(path.join(data, "terms-" + topic + ".json"));
    assert.ok(terms.terms.length >= 5, "term bank should retain at least five terms");
    for (const term of terms.terms.slice(0, 5)) {
      assert.equal(term.topic, topic);
      assert.ok(term.term && term.sub);
      assert.equal(term.clues.length, 3);
      assert.ok(term.forbidden.length >= 4 && term.forbidden.length <= 6);
      for (const clue of term.clues) {
        assert.ok(!clue.toLowerCase().includes(term.term.toLowerCase()),
          "clue reveals its term: " + term.term);
      }
    }
  }
});

test("histology True/False batch is registered, source-linked and unverified", () => {
  const id = "tf-histology-batch-01";
  assert.ok(manifest.questions.includes(id));
  const bank = json(path.join(data, "questions", id + ".json"));
  assert.ok(bank.questions.length >= 15, "histology T/F bank should retain at least fifteen stems");

  for (const stem of bank.questions) {
    assert.equal(stem.type, "tf");
    assert.ok(topics.includes(stem.topic) || ["gh-connective-tissue", "gh-epithelium"].includes(stem.topic));
    assert.ok(stem.verified !== true);
    assert.ok(Array.isArray(stem.references) && stem.references.length > 0);
    assert.ok(stem.references.every(url => /^https:\/\//.test(url)));
    assert.ok(stem.items.length >= 4 && stem.items.length <= 5);
    assert.ok(stem.items.some(item => item.answer === true));
    assert.ok(stem.items.some(item => item.answer === false));
    for (const item of stem.items) {
      assert.equal(typeof item.answer, "boolean");
      assert.ok(typeof item.explain === "string" && item.explain.trim());
    }
  }
});

test("first physiology terms batch is registered and structurally complete", () => {
  const physiologyTopics = [
    "pb-platelets-and-haemostasis",
    "pb-blood-groups",
    "pi-motor-functions-of-the-gi-tract",
    "pi-digestion-and-absorption",
    "pi-accessory-organs",
    "phys-renal-structure",
    "phys-urine-formation",
    "phys-urine-concentration",
    "phys-renal-acidbase",
    "phys-renal-tests-failure",
    "pi-diets-bmr-and-malnutrition",
    "phys-micturition",
    "phys-dialysis-diuretics",
    "phys-renal-endocrine",
    "phys-skin",
    "phys-temperature",
    "pe-hypothalamus-and-pituitary",
    "pe-adrenal-glands",
    "pe-pancreas",
    "pe-gonadal-hormones",
    "pe-other-hormones",
    "pp-male-reproductive-system",
    "pp-female-reproductive-system-and-ovarian-cycle",
    "pp-pregnancy-and-parturition",
    "pp-contraception"
  ];
  for (const topic of physiologyTopics) {
    assert.ok(manifest.terms.includes("terms-" + topic));
    const bank = json(path.join(data, "terms-" + topic + ".json"));
    assert.ok(bank.terms.length >= 5, "term bank should retain at least five terms");
    for (const term of bank.terms.slice(0, 5)) {
      assert.equal(term.topic, topic);
      assert.equal(term.clues.length, 3);
      assert.ok(term.forbidden.length >= 4 && term.forbidden.length <= 6);
      assert.ok(term.clues.every(clue => !clue.toLowerCase().includes(term.term.toLowerCase())));
    }
  }
});

test("Biochemistry terminology gaps are now filled for the five general topics", () => {
  const biochemistryTopics = [
    "bc-chemistry-of-biomolecules",
    "bc-amino-acids-and-proteins",
    "bc-nucleotides-and-nucleic-acids",
    "bc-enzymes-and-bioenergetics",
    "bc-vitamins-and-coenzymes"
  ];
  for (const topic of biochemistryTopics) {
    assert.ok(manifest.terms.includes("terms-" + topic));
    const bank = json(path.join(data, "terms-" + topic + ".json"));
    assert.ok(bank.terms.length >= 5, "term bank should retain at least five terms");
    for (const term of bank.terms.slice(0, 5)) {
      assert.equal(term.topic, topic);
      assert.equal(term.clues.length, 3);
      assert.ok(term.forbidden.length >= 4 && term.forbidden.length <= 6);
    }
  }
});

test("Behavioural Sciences topics have MCQ, terminology and T/F starter banks", () => {
  const behaviouralTopics = [
    "bh-medical-psychology",
    "bh-medical-sociology",
    "bh-statistics-for-medicine"
  ];
  for (const topic of behaviouralTopics) {
    assert.ok(manifest.questions.includes(topic));
    assert.ok(manifest.terms.includes("terms-" + topic));
    const mcq = json(path.join(data, "questions", topic + ".json"));
    assert.ok(mcq.questions.length >= 8, "topic bank should retain at least eight MCQs");
    assert.deepEqual([0, 1, 2, 3].map(i => mcq.questions.slice(0, 8).filter(q => q.answer === i).length), [2, 2, 2, 2]);
    assert.ok(mcq.questions.every(q => q.open.accept.length >= 2 && q.verified !== true));
    const terms = json(path.join(data, "terms-" + topic + ".json"));
    assert.ok(terms.terms.length >= 5, "term bank should retain at least five terms");
    assert.ok(terms.terms.every(term => term.clues.length === 3 && term.forbidden.length >= 4 && term.forbidden.length <= 6));
  }
  const tfId = "tf-behavioural-sciences-batch-01";
  assert.ok(manifest.questions.includes(tfId));
  const tf = json(path.join(data, "questions", tfId + ".json"));
  assert.ok(tf.questions.length >= 9, "T/F bank should retain at least the original batch size");
  for (const stem of tf.questions) {
    assert.ok(behaviouralTopics.includes(stem.topic));
    assert.ok(stem.verified !== true);
    assert.ok(stem.references.every(url => /^https:\/\//.test(url)));
    assert.ok(stem.items.length >= 4 && stem.items.length <= 5);
    assert.ok(stem.items.some(item => item.answer === true));
    assert.ok(stem.items.some(item => item.answer === false));
  }
});

test("first Pharmacology batch has balanced MCQs, terminology and source-linked T/F", () => {
  const topics = [
    "pn2-cholinergic-agonists-and-antagonists",
    "pn2-adrenergic-stimulants-and-blockers",
    "pn2-autacoids",
    "ps-drugs-acting-on-the-alimentary-system",
    "ps-drugs-acting-on-the-respiratory-system"
  ];
  for (const topic of topics) {
    assert.ok(manifest.questions.includes(topic));
    assert.ok(manifest.terms.includes("terms-" + topic));
    const mcq = json(path.join(data, "questions", topic + ".json"));
    assert.ok(mcq.questions.length >= 8, "topic bank should retain at least eight MCQs");
    assert.deepEqual([0, 1, 2, 3].map(i => mcq.questions.slice(0, 8).filter(q => q.answer === i).length), [2, 2, 2, 2]);
    assert.ok(mcq.questions.slice(0, 8).every(q => q.verified !== true && q.open && q.open.accept.length >= 2));
    const terms = json(path.join(data, "terms-" + topic + ".json"));
    assert.ok(terms.terms.length >= 5, "term bank should retain at least five terms");
    assert.ok(terms.terms.every(term => term.clues.length === 3 && term.forbidden.length >= 4 && term.forbidden.length <= 6));
  }
  const tfId = "tf-pharmacology-batch-01";
  assert.ok(manifest.questions.includes(tfId));
  const tf = json(path.join(data, "questions", tfId + ".json"));
  assert.ok(tf.questions.length >= 6, "T/F bank should retain at least the original batch size");
  for (const stem of tf.questions) {
    assert.ok(["pn2-autacoids", "ps-drugs-acting-on-the-alimentary-system"].includes(stem.topic));
    assert.ok(stem.verified !== true && stem.references.every(url => /^https:\/\//.test(url)));
    assert.ok(stem.items.length >= 4 && stem.items.length <= 5);
    assert.ok(stem.items.some(item => item.answer === true));
    assert.ok(stem.items.some(item => item.answer === false));
  }
});

test("second Pharmacology batch has balanced MCQs and complete terminology", () => {
  const topics = [
    "ps-drugs-acting-on-blood-forming-organs-and-coagula",
    "ps-drugs-acting-on-the-cardiovascular-system",
    "ps-diuretics-and-the-urinary-system",
    "ps-antibacterial-drugs-and-tuberculosis-and-leprosy",
    "ps-antifungal-antiviral-and-antiprotozoal-drugs"
  ];
  for (const topic of topics) {
    assert.ok(manifest.questions.includes(topic));
    assert.ok(manifest.terms.includes("terms-" + topic));
    const mcq = json(path.join(data, "questions", topic + ".json"));
    assert.ok(mcq.questions.length >= 8, "topic bank should retain at least eight MCQs");
    assert.deepEqual([0, 1, 2, 3].map(i => mcq.questions.slice(0, 8).filter(q => q.answer === i).length), [2, 2, 2, 2]);
    assert.ok(mcq.questions.slice(0, 8).every(q => q.verified !== true && q.open && q.open.accept.length >= 2));
    const terms = json(path.join(data, "terms-" + topic + ".json"));
    assert.ok(terms.terms.length >= 5, "term bank should retain at least five terms");
    for (const term of terms.terms.slice(0, 5)) {
      assert.equal(term.clues.length, 3);
      assert.ok(term.forbidden.length >= 4 && term.forbidden.length <= 6);
      assert.ok(term.clues.every(clue => !clue.toLowerCase().includes(term.term.toLowerCase())));
    }
  }
});

test("third Pharmacology batch has balanced MCQs, terms and source-linked T/F", () => {
  const topics = [
    "ps-antimalarial-and-anthelmintic-drugs",
    "ps-chemotherapy-of-malignant-disease",
    "ps-anaesthetics-and-neuromuscular-blockers",
    "ps-anticonvulsants-and-drugs-for-parkinsonism",
    "ps-antipsychotics-antidepressants-and-anxiolytics"
  ];
  for (const topic of topics) {
    assert.ok(manifest.questions.includes(topic));
    assert.ok(manifest.terms.includes("terms-" + topic));
    const mcq = json(path.join(data, "questions", topic + ".json"));
    assert.ok(mcq.questions.length >= 8, "topic bank should retain at least eight MCQs");
    assert.deepEqual([0, 1, 2, 3].map(i => mcq.questions.slice(0, 8).filter(q => q.answer === i).length), [2, 2, 2, 2]);
    assert.ok(mcq.questions.slice(0, 8).every(q => q.verified !== true && q.open && q.open.accept.length >= 2));
    const terms = json(path.join(data, "terms-" + topic + ".json"));
    assert.ok(terms.terms.length >= 5, "term bank should retain at least five terms");
    for (const term of terms.terms.slice(0, 5)) {
      assert.equal(term.clues.length, 3);
      assert.ok(term.forbidden.length >= 4 && term.forbidden.length <= 6);
      assert.ok(term.clues.every(clue => !clue.toLowerCase().includes(term.term.toLowerCase())));
    }
  }
  const tfId = "tf-pharmacology-batch-02";
  assert.ok(manifest.questions.includes(tfId));
  const tf = json(path.join(data, "questions", tfId + ".json"));
  assert.ok(tf.questions.length >= 9, "T/F bank should retain at least the original batch size");
  for (const stem of tf.questions) {
    assert.ok(["ps-chemotherapy-of-malignant-disease", "ps-anaesthetics-and-neuromuscular-blockers", "ps-antipsychotics-antidepressants-and-anxiolytics"].includes(stem.topic));
    assert.ok(stem.verified !== true && stem.references.every(url => /^https:\/\//.test(url)));
    assert.ok(stem.items.length >= 4 && stem.items.length <= 5);
    assert.ok(stem.items.some(item => item.answer === true));
    assert.ok(stem.items.some(item => item.answer === false));
  }
});

test("final Pharmacology batch completes all remaining Pharmacology topic files", () => {
  const topics = [
    "ps-analgesics-nsaids-and-drugs-for-joint-disease-an",
    "ps-endocrine-pharmacology",
    "ps-drugs-in-obstetrics-and-gynaecology",
    "ps-drugs-acting-on-the-skin",
    "pq-essential-drugs-list-and-good-prescribing",
    "pq-pharmacoepidemiology-and-pharmacoeconomics"
  ];
  for (const topic of topics) {
    assert.ok(manifest.questions.includes(topic));
    assert.ok(manifest.terms.includes("terms-" + topic));
    const mcq = json(path.join(data, "questions", topic + ".json"));
    assert.ok(mcq.questions.length >= 8, "topic bank should retain at least eight MCQs");
    assert.deepEqual([0, 1, 2, 3].map(i => mcq.questions.slice(0, 8).filter(q => q.answer === i).length), [2, 2, 2, 2]);
    assert.ok(mcq.questions.slice(0, 8).every(q => q.verified !== true && q.open && q.open.accept.length >= 2));
    const terms = json(path.join(data, "terms-" + topic + ".json"));
    assert.ok(terms.terms.length >= 5, "term bank should retain at least five terms");
    for (const term of terms.terms.slice(0, 5)) {
      assert.equal(term.clues.length, 3);
      assert.ok(term.forbidden.length >= 4 && term.forbidden.length <= 6);
      assert.ok(term.clues.every(clue => !clue.toLowerCase().includes(term.term.toLowerCase())));
    }
  }
  const tfId = "tf-pharmacology-batch-03";
  assert.ok(manifest.questions.includes(tfId));
  const tf = json(path.join(data, "questions", tfId + ".json"));
  assert.ok(tf.questions.length >= 12, "T/F bank should retain at least the original batch size");
  const acceptedTopics = ["ps-analgesics-nsaids-and-drugs-for-joint-disease-an", "ps-drugs-in-obstetrics-and-gynaecology", "ps-drugs-acting-on-the-skin", "pq-pharmacoepidemiology-and-pharmacoeconomics", "pm-introduction-to-pharmacology-drug-discovery-and-development", "pq-essential-drugs-list-and-good-prescribing", "pm-scope-sources-and-routes-of-administration"];
  for (const stem of tf.questions) {
    assert.ok(acceptedTopics.includes(stem.topic));
    assert.ok(stem.verified !== true && stem.references.every(url => /^https:\/\//.test(url)));
    assert.ok(stem.items.length >= 4 && stem.items.length <= 5);
    assert.ok(stem.items.some(item => item.answer === true));
    assert.ok(stem.items.some(item => item.answer === false));
  }
});

test("first Pathology batch has balanced MCQs and complete terminology", () => {
  const topics = [
    "pas-cardiovascular-system",
    "pas-central-nervous-system",
    "pas-alimentary-system-and-hepatobiliary",
    "pas-endocrine-system",
    "pas-respiratory-system"
  ];
  for (const topic of topics) {
    assert.ok(manifest.questions.includes(topic));
    assert.ok(manifest.terms.includes("terms-" + topic));
    const mcq = json(path.join(data, "questions", topic + ".json"));
    assert.ok(mcq.questions.length >= 8, "topic bank should retain at least eight MCQs");
    assert.deepEqual([0, 1, 2, 3].map(i => mcq.questions.slice(0, 8).filter(q => q.answer === i).length), [2, 2, 2, 2]);
    assert.ok(mcq.questions.slice(0, 8).every(q => q.verified !== true && q.open && q.open.accept.length >= 2));
    const terms = json(path.join(data, "terms-" + topic + ".json"));
    assert.ok(terms.terms.length >= 5, "term bank should retain at least five terms");
    for (const term of terms.terms.slice(0, 5)) {
      assert.equal(term.clues.length, 3);
      assert.ok(term.forbidden.length >= 4 && term.forbidden.length <= 6);
      assert.ok(term.clues.every(clue => !clue.toLowerCase().includes(term.term.toLowerCase())));
    }
  }
});

test("second Pathology batch has balanced MCQs, terms and source-linked T/F", () => {
  const topics = [
    "pas-male-and-female-reproductive-organs",
    "pas-musculoskeletal-system",
    "pas-skin",
    "pas-urinary-system",
    "pas-lymphoreticular-system"
  ];
  for (const topic of topics) {
    assert.ok(manifest.questions.includes(topic));
    assert.ok(manifest.terms.includes("terms-" + topic));
    const mcq = json(path.join(data, "questions", topic + ".json"));
    assert.ok(mcq.questions.length >= 8, "topic bank should retain at least eight MCQs");
    assert.deepEqual([0, 1, 2, 3].map(i => mcq.questions.slice(0, 8).filter(q => q.answer === i).length), [2, 2, 2, 2]);
    assert.ok(mcq.questions.slice(0, 8).every(q => q.verified !== true && q.open && q.open.accept.length >= 2));
    const terms = json(path.join(data, "terms-" + topic + ".json"));
    assert.ok(terms.terms.length >= 5, "term bank should retain at least five terms");
    for (const term of terms.terms.slice(0, 5)) {
      assert.equal(term.clues.length, 3);
      assert.ok(term.forbidden.length >= 4 && term.forbidden.length <= 6);
      assert.ok(term.clues.every(clue => !clue.toLowerCase().includes(term.term.toLowerCase())));
    }
  }
  const tfId = "tf-pathology-batch-02";
  assert.ok(manifest.questions.includes(tfId));
  const tf = json(path.join(data, "questions", tfId + ".json"));
  assert.ok(tf.questions.length >= 12, "T/F bank should retain at least the original batch size");
  for (const stem of tf.questions) {
    assert.ok(["pas-male-and-female-reproductive-organs", "pas-musculoskeletal-system", "pas-skin", "pas-lymphoreticular-system"].includes(stem.topic));
    assert.ok(stem.verified !== true && stem.references.every(url => /^https:\/\//.test(url)));
    assert.ok(stem.items.length >= 4 && stem.items.length <= 5);
    assert.ok(stem.items.some(item => item.answer === true));
    assert.ok(stem.items.some(item => item.answer === false));
  }
});

test("third Pathology batch has balanced MCQs, terms and source-linked T/F", () => {
  const topics = [
    "pas-head-and-neck",
    "pac-urinalysis-and-csf-examination",
    "pac-fluid-electrolyte-and-acid-base-disorders",
    "pac-glucose-homeostasis-and-diabetes-mellitus",
    "pac-proteins-enzymes-and-lipids-in-diagnosis"
  ];
  for (const topic of topics) {
    assert.ok(manifest.questions.includes(topic));
    assert.ok(manifest.terms.includes("terms-" + topic));
    const mcq = json(path.join(data, "questions", topic + ".json"));
    assert.ok(mcq.questions.length >= 8, "topic bank should retain at least eight MCQs");
    assert.deepEqual([0, 1, 2, 3].map(i => mcq.questions.slice(0, 8).filter(q => q.answer === i).length), [2, 2, 2, 2]);
    assert.ok(mcq.questions.slice(0, 8).every(q => q.verified !== true && q.open && q.open.accept.length >= 2));
    const terms = json(path.join(data, "terms-" + topic + ".json"));
    assert.ok(terms.terms.length >= 5, "term bank should retain at least five terms");
    for (const term of terms.terms.slice(0, 5)) {
      assert.equal(term.clues.length, 3);
      assert.ok(term.forbidden.length >= 4 && term.forbidden.length <= 6);
      assert.ok(term.clues.every(clue => !clue.toLowerCase().includes(term.term.toLowerCase())));
    }
  }
  const tfId = "tf-pathology-batch-03";
  assert.ok(manifest.questions.includes(tfId));
  const tf = json(path.join(data, "questions", tfId + ".json"));
  assert.ok(tf.questions.length >= 12, "T/F bank should retain at least the original batch size");
  for (const stem of tf.questions) {
    assert.ok(["pas-head-and-neck", "pac-urinalysis-and-csf-examination", "pac-fluid-electrolyte-and-acid-base-disorders", "pac-proteins-enzymes-and-lipids-in-diagnosis"].includes(stem.topic));
    assert.ok(stem.verified !== true && stem.references.every(url => /^https:\/\//.test(url)));
    assert.ok(stem.items.length >= 4 && stem.items.length <= 5);
    assert.ok(stem.items.some(item => item.answer === true));
    assert.ok(stem.items.some(item => item.answer === false));
  }
});

test("fourth Pathology batch has balanced MCQs, terms and source-linked T/F", () => {
  const topics = [
    "pac-calcium-phosphate-bone-and-metabolic-bone-diseas",
    "pac-liver-renal-and-gi-function-tests",
    "pac-endocrine-chemical-pathology",
    "pac-vitamins-trace-elements-and-nutritional-disorder",
    "pac-tumour-markers"
  ];
  for (const topic of topics) {
    assert.ok(manifest.questions.includes(topic));
    assert.ok(manifest.terms.includes("terms-" + topic));
    const mcq = json(path.join(data, "questions", topic + ".json"));
    assert.ok(mcq.questions.length >= 8, "topic bank should retain at least eight MCQs");
    assert.deepEqual([0, 1, 2, 3].map(i => mcq.questions.slice(0, 8).filter(q => q.answer === i).length), [2, 2, 2, 2]);
    assert.ok(mcq.questions.slice(0, 8).every(q => q.verified !== true && q.open && q.open.accept.length >= 2));
    const terms = json(path.join(data, "terms-" + topic + ".json"));
    assert.ok(terms.terms.length >= 5, "term bank should retain at least five terms");
    for (const term of terms.terms.slice(0, 5)) {
      assert.equal(term.clues.length, 3);
      assert.ok(term.forbidden.length >= 4 && term.forbidden.length <= 6);
      assert.ok(term.clues.every(clue => !clue.toLowerCase().includes(term.term.toLowerCase())));
    }
  }
  const tfId = "tf-pathology-batch-04";
  assert.ok(manifest.questions.includes(tfId));
  const tf = json(path.join(data, "questions", tfId + ".json"));
  assert.ok(tf.questions.length >= 15, "T/F bank should retain at least the original batch size");
  const acceptedTopics = topics.concat(["pah-anaemias", "pah-haemostasis-and-bleeding-disorders", "pah-blood-groups-and-transfusion", "pah-aplastic-anaemia-leukaemias-and-lymphomas"]);
  for (const stem of tf.questions) {
    assert.ok(acceptedTopics.includes(stem.topic));
    assert.ok(stem.verified !== true && stem.references.every(url => /^https:\/\//.test(url)));
    assert.ok(stem.items.length >= 4 && stem.items.length <= 5);
    assert.ok(stem.items.some(item => item.answer === true));
    assert.ok(stem.items.some(item => item.answer === false));
  }
});

test("fifth Pathology batch has balanced haematology MCQs, terms and source-linked T/F", () => {
  const topics = [
    "pah-haemolytic-anaemias-and-haemoglobinopathies",
    "pah-aplastic-anaemia-leukaemias-and-lymphomas",
    "pah-myeloproliferative-disorders-and-myeloma",
    "pah-blood-groups-and-transfusion",
    "pah-thrombosis"
  ];
  for (const topic of topics) {
    assert.ok(manifest.questions.includes(topic));
    assert.ok(manifest.terms.includes("terms-" + topic));
    const mcq = json(path.join(data, "questions", topic + ".json"));
    assert.ok(mcq.questions.length >= 8, "topic bank should retain at least eight MCQs");
    assert.deepEqual([0, 1, 2, 3].map(i => mcq.questions.slice(0, 8).filter(q => q.answer === i).length), [2, 2, 2, 2]);
    assert.ok(mcq.questions.slice(0, 8).every(q => q.verified !== true && q.open && q.open.accept.length >= 2));
    const terms = json(path.join(data, "terms-" + topic + ".json"));
    assert.ok(terms.terms.length >= 5, "term bank should retain at least five terms");
    for (const term of terms.terms.slice(0, 5)) {
      assert.equal(term.clues.length, 3);
      assert.ok(term.forbidden.length >= 4 && term.forbidden.length <= 6);
      assert.ok(term.clues.every(clue => !clue.toLowerCase().includes(term.term.toLowerCase())));
    }
  }
  const tfId = "tf-pathology-batch-05";
  assert.ok(manifest.questions.includes(tfId));
  const tf = json(path.join(data, "questions", tfId + ".json"));
  assert.ok(tf.questions.length >= 15, "T/F bank should retain at least the original batch size");
  const acceptedTopics = topics.concat(["pah-anaemias", "pah-haemostasis-and-bleeding-disorders", "pah-blood-groups-and-transfusion", "pah-aplastic-anaemia-leukaemias-and-lymphomas"]);
  for (const stem of tf.questions) {
    assert.ok(acceptedTopics.includes(stem.topic));
    assert.ok(stem.verified !== true && stem.references.every(url => /^https:\/\//.test(url)));
    assert.ok(stem.items.length >= 4 && stem.items.length <= 5);
    assert.ok(stem.items.some(item => item.answer === true));
    assert.ok(stem.items.some(item => item.answer === false));
  }
});

test("sixth Pathology batch has balanced MCQs, terms and source-linked T/F", () => {
  const topics = [
    "pah-anaemias",
    "pah-haemostasis-and-bleeding-disorders",
    "pai-hla-autoimmunity-and-immunodeficiency",
    "pai-vaccines-and-serology",
    "pam-mycobacteria-chlamydia-rickettsia-and-venereolog"
  ];
  for (const topic of topics) {
    assert.ok(manifest.questions.includes(topic));
    assert.ok(manifest.terms.includes("terms-" + topic));
    const mcq = json(path.join(data, "questions", topic + ".json"));
    assert.ok(mcq.questions.length >= 8, "topic bank should retain at least eight MCQs");
    assert.deepEqual([0, 1, 2, 3].map(i => mcq.questions.slice(0, 8).filter(q => q.answer === i).length), [2, 2, 2, 2]);
    assert.ok(mcq.questions.slice(0, 8).every(q => q.verified !== true && q.open && q.open.accept.length >= 2));
    const terms = json(path.join(data, "terms-" + topic + ".json"));
    assert.ok(terms.terms.length >= 5, "term bank should retain at least five terms");
    for (const term of terms.terms.slice(0, 5)) {
      assert.equal(term.clues.length, 3);
      assert.ok(term.forbidden.length >= 4 && term.forbidden.length <= 6);
      assert.ok(term.clues.every(clue => !clue.toLowerCase().includes(term.term.toLowerCase())));
    }
  }
  const tfId = "tf-pathology-batch-06";
  assert.ok(manifest.questions.includes(tfId));
  const tf = json(path.join(data, "questions", tfId + ".json"));
  assert.ok(tf.questions.length >= 9, "T/F bank should retain at least the original batch size");
  for (const stem of tf.questions) {
    assert.ok(["pai-hla-autoimmunity-and-immunodeficiency", "pai-vaccines-and-serology", "pam-mycobacteria-chlamydia-rickettsia-and-venereolog"].includes(stem.topic));
    assert.ok(stem.verified !== true && stem.references.every(url => /^https:\/\//.test(url)));
    assert.ok(stem.items.length >= 4 && stem.items.length <= 5);
    assert.ok(stem.items.some(item => item.answer === true));
    assert.ok(stem.items.some(item => item.answer === false));
  }
});

test("seventh Pathology batch has balanced MCQs, terms and source-linked T/F", () => {
  const topics = [
    "pai-hiv-and-aids",
    "pam-viruses",
    "pam-fungi",
    "pam-malaria-and-blood-parasites",
    "pam-intestinal-and-tissue-helminths"
  ];
  for (const topic of topics) {
    assert.ok(manifest.questions.includes(topic));
    assert.ok(manifest.terms.includes("terms-" + topic));
    const mcq = json(path.join(data, "questions", topic + ".json"));
    assert.ok(mcq.questions.length >= 8, "topic bank should retain at least eight MCQs");
    assert.deepEqual([0, 1, 2, 3].map(i => mcq.questions.slice(0, 8).filter(q => q.answer === i).length), [2, 2, 2, 2]);
    assert.ok(mcq.questions.slice(0, 8).every(q => q.verified !== true && q.open && q.open.accept.length >= 2));
    const terms = json(path.join(data, "terms-" + topic + ".json"));
    assert.ok(terms.terms.length >= 5, "term bank should retain at least five terms");
    for (const term of terms.terms.slice(0, 5)) {
      assert.equal(term.clues.length, 3);
      assert.ok(term.forbidden.length >= 4 && term.forbidden.length <= 6);
      assert.ok(term.clues.every(clue => !clue.toLowerCase().includes(term.term.toLowerCase())));
    }
  }
  const tfId = "tf-pathology-batch-07";
  assert.ok(manifest.questions.includes(tfId));
  const tf = json(path.join(data, "questions", tfId + ".json"));
  assert.ok(tf.questions.length >= 12, "T/F bank should retain at least the original batch size");
  for (const stem of tf.questions) {
    assert.ok(["pam-viruses", "pam-fungi", "pam-malaria-and-blood-parasites", "pam-intestinal-and-tissue-helminths"].includes(stem.topic));
    assert.ok(stem.verified !== true && stem.references.every(url => /^https:\/\//.test(url)));
    assert.ok(stem.items.length >= 4 && stem.items.length <= 5);
    assert.ok(stem.items.some(item => item.answer === true));
    assert.ok(stem.items.some(item => item.answer === false));
  }
});

test("eighth Pathology batch completes the remaining MCQ and terminology topics", () => {
  const topics = [
    "pam-systemic-and-hospital-acquired-infections",
    "pam-principles-of-chemotherapy-and-zoonoses",
    "paf-wounds-firearms-and-road-traffic-injuries",
    "paf-asphyxia-drowning-and-burns",
    "paf-poisoning-and-alcohol",
    "paf-medico-legal-reports-and-court"
  ];
  for (const topic of topics) {
    assert.ok(manifest.questions.includes(topic));
    assert.ok(manifest.terms.includes("terms-" + topic));
    const mcq = json(path.join(data, "questions", topic + ".json"));
    assert.ok(mcq.questions.length >= 8, "topic bank should retain at least eight MCQs");
    assert.deepEqual([0, 1, 2, 3].map(i => mcq.questions.slice(0, 8).filter(q => q.answer === i).length), [2, 2, 2, 2]);
    assert.ok(mcq.questions.slice(0, 8).every(q => q.verified !== true && q.open && q.open.accept.length >= 2));
    const terms = json(path.join(data, "terms-" + topic + ".json"));
    assert.ok(terms.terms.length >= 5, "term bank should retain at least five terms");
    for (const term of terms.terms.slice(0, 5)) {
      assert.equal(term.clues.length, 3);
      assert.ok(term.forbidden.length >= 4 && term.forbidden.length <= 6);
      assert.ok(term.clues.every(clue => !clue.toLowerCase().includes(term.term.toLowerCase())));
    }
  }
  const tfId = "tf-pathology-batch-08";
  assert.ok(manifest.questions.includes(tfId));
  const tf = json(path.join(data, "questions", tfId + ".json"));
  assert.ok(tf.questions.length >= 18, "T/F bank should retain at least the original batch size");
  for (const stem of tf.questions) {
    assert.ok(topics.concat(["pam-gram-positive-and-gram-negative-bacteria", "pam-viruses", "pam-fungi"]).includes(stem.topic));
    assert.ok(stem.verified !== true && stem.references.every(url => /^https:\/\//.test(url)));
    assert.ok(stem.items.length >= 4 && stem.items.length <= 5);
    assert.ok(stem.items.some(item => item.answer === true));
    assert.ok(stem.items.some(item => item.answer === false));
  }
});

test("ninth Pathology batch completes the remaining T/F-only topics", () => {
  const topics = [
    "pag-genetic-basis-of-disease",
    "pag-disorders-of-nutrition",
    "pac-laboratory-principles-specimens-and-reference-va",
    "pah-blood-counts-films-and-routine-tests",
    "pai-lymphocytes-immunoglobulins-complement-and-cytok",
    "pam-gram-positive-and-gram-negative-bacteria",
    "pam-enteric-infections-and-typhoid",
    "paf-medico-legal-system-and-death"
  ];
  const tfId = "tf-pathology-batch-09";
  assert.ok(manifest.questions.includes(tfId));
  const tf = json(path.join(data, "questions", tfId + ".json"));
  assert.ok(tf.questions.length >= 24, "T/F bank should retain at least the original batch size");
  for (const topic of topics) {
    assert.ok(tf.questions.some(stem => stem.topic === topic));
    assert.ok(tf.questions.filter(stem => stem.topic === topic).length >= 3);
  }
  for (const stem of tf.questions) {
  const acceptedTopics = topics.concat(["pah-anaemias", "pah-haemostasis-and-bleeding-disorders", "pah-blood-groups-and-transfusion", "pah-aplastic-anaemia-leukaemias-and-lymphomas"]);
    assert.ok(acceptedTopics.includes(stem.topic));
    assert.ok(stem.verified !== true && stem.references.every(url => /^https:\/\//.test(url)));
    assert.ok(stem.items.length >= 4 && stem.items.length <= 5);
    assert.ok(stem.items.some(item => item.answer === true));
    assert.ok(stem.items.some(item => item.answer === false));
  }
});

test("Internal Medicine batch one has balanced MCQs, terms and source-linked T/F", () => {
  const topics = [
    "ms-general",
    "ms-cardiology",
    "ms-respiratory-medicine",
    "ms-gastroenterology-and-hepatology",
    "ms-endocrinology-and-diabetes"
  ];
  for (const topic of topics) {
    assert.ok(manifest.questions.includes(topic));
    assert.ok(manifest.terms.includes("terms-" + topic));
    const mcq = json(path.join(data, "questions", topic + ".json"));
    assert.ok(mcq.questions.length >= 8, "topic bank should retain at least eight MCQs");
    assert.deepEqual([0, 1, 2, 3].map(i => mcq.questions.slice(0, 8).filter(q => q.answer === i).length), [2, 2, 2, 2]);
    assert.ok(mcq.questions.slice(0, 8).every(q => q.verified !== true && q.open && q.open.accept.length >= 2));
    const terms = json(path.join(data, "terms-" + topic + ".json"));
    assert.ok(terms.terms.length >= 5, "term bank should retain at least five terms");
    for (const term of terms.terms.slice(0, 5)) {
      assert.equal(term.clues.length, 3);
      assert.ok(term.forbidden.length >= 4 && term.forbidden.length <= 6);
      assert.ok(term.clues.every(clue => !clue.toLowerCase().includes(term.term.toLowerCase())));
    }
  }
  const tfId = "tf-internal-medicine-batch-01";
  assert.ok(manifest.questions.includes(tfId));
  const tf = json(path.join(data, "questions", tfId + ".json"));
  assert.ok(tf.questions.length >= 15, "T/F bank should retain at least the original batch size");
  for (const stem of tf.questions) {
    assert.ok(topics.includes(stem.topic));
    assert.ok(stem.verified !== true && stem.references.every(url => /^https:\/\//.test(url)));
    assert.ok(stem.items.length >= 4 && stem.items.length <= 5);
    assert.ok(stem.items.some(item => item.answer === true));
    assert.ok(stem.items.some(item => item.answer === false));
  }
});
