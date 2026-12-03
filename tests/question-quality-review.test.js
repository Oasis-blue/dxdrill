"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const directory = path.resolve(__dirname, "../data/questions");
const reviewedBanks = [
  "gen-basic-genetic-counselling",
  "pp-contraception",
  "ra-musculoskeletal-system",
  "ra-vascular-system",
  "ra-neuroanatomy",
  "gen-cell-division",
  "ra-genitourinary-tract",
  "pe-other-hormones",
  "histo-sh-male-genital-system",
  "pb-blood-groups",
  "ba-molecular-biology",
  "ba-immunochemistry",
  "ba-biomembranes",
  "bc-enzymes-and-bioenergetics",
  "bc-inborn-errors-of-metabolism",
  "ba-body-fluids-and-blood-clotting",
  "ba-haemoproteins-and-haemoglobin-metabolism",
  "ba-hormones-special-organs-and-neurochemistry"
];

for (const topic of reviewedBanks) {
  test(topic + " passes the reviewed MCQ quality checks", () => {
    const bank = JSON.parse(fs.readFileSync(path.join(directory, topic + ".json"), "utf8"));
    const questions = bank.questions.filter(question => String(question.type || "mcq").toLowerCase() === "mcq");
    assert.ok(questions.length >= 25, "reviewed bank should retain at least 25 MCQs");

    const positions = [0, 0, 0, 0];
    const stems = new Set();
    let uniquelyLongestCorrect = 0;

    for (const question of questions) {
      assert.ok(question.q && question.q.trim(), question.id + " needs a stem");
      assert.equal(new Set(question.options).size, 4, question.id + " has duplicate options");
      assert.ok(Number.isInteger(question.answer) && question.answer >= 0 && question.answer < 4,
        question.id + " has an invalid answer index");
      assert.ok(question.explain && question.explain.trim().length >= 30,
        question.id + " needs a useful explanation");
      assert.ok(question.open && Array.isArray(question.open.accept) && question.open.accept.length > 0,
        question.id + " needs an open-answer companion");
      const normalisedStem = question.q.trim().toLowerCase().split(" ").filter(Boolean).join(" ");
      assert.ok(!stems.has(normalisedStem), question.id + " duplicates a stem in this bank");
      stems.add(normalisedStem);

      positions[question.answer] += 1;
      const lengths = question.options.map(option => option.length);
      const longest = Math.max(...lengths);
      if (lengths[question.answer] === longest && lengths.filter(length => length === longest).length === 1) {
        uniquelyLongestCorrect += 1;
      }
    }

    assert.ok(Math.max(...positions) - Math.min(...positions) <= 1,
      "answer positions should be balanced: " + positions.join(", "));
    assert.ok(uniquelyLongestCorrect / questions.length <= 0.40,
      "correct option is uniquely longest too often: " + uniquelyLongestCorrect + "/" + questions.length);
  });
}
