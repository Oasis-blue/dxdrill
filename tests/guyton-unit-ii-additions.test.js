"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const root = path.resolve(__dirname, "..");
function readBank(id) {
  return JSON.parse(fs.readFileSync(path.join(root, "data/questions", id + ".json"), "utf8"));
}

test("Guyton Unit II additions have unique IDs and complete MCQ structure", () => {
  const cases = [
    ["pg-cell-physiology-and-membrane-transport", [
      "pg-cell-physiology-and-membrane-transport-048",
      "pg-cell-physiology-and-membrane-transport-049",
      "pg-cell-physiology-and-membrane-transport-050"
    ]],
    ["phys-muscle", ["mus-094"]]
  ];

  for (const [bankId, expectedIds] of cases) {
    const bank = readBank(bankId);
    const ids = bank.questions.map(question => question.id);
    assert.equal(new Set(ids).size, ids.length, bankId + " contains duplicate question IDs");

    for (const id of expectedIds) {
      const question = bank.questions.find(item => item.id === id);
      assert.ok(question, "missing new question " + id);
      assert.equal(question.type, "mcq");
      assert.equal(question.verified, false, id + " must remain unverified");
      assert.equal(typeof question.q, "string");
      assert.ok(question.q.trim().length > 20, id + " has an incomplete stem");
      assert.ok(Array.isArray(question.options) && question.options.length >= 4);
      assert.ok(Number.isInteger(question.answer));
      assert.ok(question.answer >= 0 && question.answer < question.options.length);
      assert.ok(question.options.every(option => typeof option === "string" && option.trim()));
      assert.ok(typeof question.explain === "string" && question.explain.trim().length > 30);
      assert.ok(Array.isArray(question.references) && question.references.length > 0);
    }
  }
});
