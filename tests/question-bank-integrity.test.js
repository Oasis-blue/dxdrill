"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const directory = path.resolve(__dirname, "../data/questions");
const files = fs.readdirSync(directory).filter(name => name.endsWith(".json")).sort();

function readJson(file) {
  return JSON.parse(fs.readFileSync(path.join(directory, file), "utf8"));
}

test("question IDs are present and unique across all question banks", () => {
  const seen = new Map();
  const missing = [];

  for (const file of files) {
    const bank = readJson(file);
    assert.ok(Array.isArray(bank.questions), file + " must contain a questions array");
    bank.questions.forEach((question, index) => {
      if (!question.id || typeof question.id !== "string") {
        missing.push(file + "#" + index);
        return;
      }
      const previous = seen.get(question.id);
      assert.equal(previous, undefined,
        "duplicate question ID " + question.id + " in " + previous + " and " + file + "#" + index);
      seen.set(question.id, file + "#" + index);
    });
  }

  assert.deepEqual(missing, [], "questions without stable IDs: " + missing.join(", "));
});

test("MCQ records have a valid stem, options, answer index and explanation", () => {
  const failures = [];

  for (const file of files) {
    const bank = readJson(file);
    bank.questions.forEach((question, index) => {
      if (String(question.type || "").toLowerCase() !== "mcq") return;
      const where = file + "#" + index + " (" + question.id + ")";
      if (typeof question.q !== "string" || !question.q.trim()) failures.push(where + ": missing stem");
      if (!Array.isArray(question.options) || question.options.length < 2) {
        failures.push(where + ": needs at least two options");
      } else if (question.options.some(option => typeof option !== "string" || !option.trim())) {
        failures.push(where + ": has an empty/non-string option");
      }
      if (!Number.isInteger(question.answer) || !Array.isArray(question.options) ||
          question.answer < 0 || question.answer >= question.options.length) {
        failures.push(where + ": answer index is outside the options array");
      }
      if (typeof question.explain !== "string" || !question.explain.trim()) {
        failures.push(where + ": missing explanation");
      }
    });
  }

  assert.deepEqual(failures, [], "MCQ structural defects:\n" + failures.join("\n"));
});
