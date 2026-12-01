"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const root = path.resolve(__dirname, "..");
const dataDir = path.join(root, "data");
const manifestPath = path.join(dataDir, "manifest.json");

function readJson(file) {
  return JSON.parse(fs.readFileSync(file, "utf8"));
}

function jsonFiles(directory, pattern) {
  return fs.readdirSync(directory)
    .filter(name => pattern.test(name))
    .sort();
}

test("manifest lists every question and term bank file", () => {
  const manifest = readJson(manifestPath);
  assert.ok(Array.isArray(manifest.questions), "manifest.questions must be an array");
  assert.ok(Array.isArray(manifest.terms), "manifest.terms must be an array");

  const questionFiles = jsonFiles(path.join(dataDir, "questions"), /\.json$/);
  const termFiles = jsonFiles(dataDir, /^terms?-.*\.json$/);
  const expectedQuestions = questionFiles.map(name => name.replace(/\.json$/, "")).sort();
  const expectedTerms = termFiles.map(name => name.replace(/\.json$/, "")).sort();

  assert.equal(new Set(manifest.questions).size, manifest.questions.length,
    "manifest.questions contains duplicate entries");
  assert.equal(new Set(manifest.terms).size, manifest.terms.length,
    "manifest.terms contains duplicate entries");

  assert.deepEqual([...manifest.questions].sort(), expectedQuestions,
    "question manifest is out of sync with data/questions/*.json");
  assert.deepEqual([...manifest.terms].sort(), expectedTerms,
    "term manifest is out of sync with data/terms?-*.json");
});

test("every manifest entry resolves to valid JSON with the expected bank array", () => {
  const manifest = readJson(manifestPath);

  for (const id of manifest.questions) {
    const file = path.join(dataDir, "questions", id + ".json");
    assert.ok(fs.existsSync(file), "missing question bank: " + id);
    const bank = readJson(file);
    assert.ok(bank && typeof bank === "object" && !Array.isArray(bank),
      "question bank must be an object: " + id);
    assert.ok(Array.isArray(bank.questions), "question bank has no questions array: " + id);
  }

  for (const id of manifest.terms) {
    const file = path.join(dataDir, id + ".json");
    assert.ok(fs.existsSync(file), "missing term bank: " + id);
    const bank = readJson(file);
    assert.ok(bank && typeof bank === "object" && !Array.isArray(bank),
      "term bank must be an object: " + id);
    assert.ok(Array.isArray(bank.terms), "term bank has no terms array: " + id);
  }
});
