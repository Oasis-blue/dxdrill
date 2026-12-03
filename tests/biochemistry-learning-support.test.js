"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const directory = path.resolve(__dirname, "../data/questions");
const biochemistryTopics = [
  "bc-chemistry-of-biomolecules",
  "bc-amino-acids-and-proteins",
  "bc-nucleotides-and-nucleic-acids",
  "bc-enzymes-and-bioenergetics",
  "bc-vitamins-and-coenzymes",
  "bc-metabolism-of-biomolecules",
  "bc-inborn-errors-of-metabolism",
  "ba-hormones-special-organs-and-neurochemistry",
  "ba-biochemistry-of-muscle-contraction",
  "ba-body-fluids-and-blood-clotting",
  "ba-haemoproteins-and-haemoglobin-metabolism",
  "ba-biomembranes",
  "ba-molecular-biology",
  "ba-recombinant-dna-and-genetic-diagnosis",
  "ba-detoxification-and-xenobiotics",
  "ba-immunochemistry",
  "ba-nutrition-vitamin-and-mineral-metabolism"
];

test("Biochemistry MCQs provide explanations and open-answer variants", () => {
  const failures = [];
  for (const topic of biochemistryTopics) {
    const bank = JSON.parse(fs.readFileSync(path.join(directory, topic + ".json"), "utf8"));
    for (const question of bank.questions || []) {
      if (String(question.type || "mcq").toLowerCase() === "tf") continue;
      if (typeof question.explain !== "string" || question.explain.trim().length < 30) {
        failures.push(topic + "/" + question.id + ": missing useful explanation");
      }
      if (!question.open || !Array.isArray(question.open.accept) || question.open.accept.length === 0) {
        failures.push(topic + "/" + question.id + ": missing open-answer variants");
      }
    }
  }
  assert.deepEqual(failures, [], failures.join("\n"));
});
