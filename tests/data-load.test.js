"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

function bootLoader(withFailures = true) {
  const captures = [];
  const DX = { errors: { capture: (...args) => captures.push(args) } };
  const curriculum = {
    subjects: [{ id: "subject-a", areas: [{ id: "area-a", topics: [{ id: "topic-a" }] }] }]
  };
  const manifest = withFailures ? { questions: ["good-bank", "missing-bank"], terms: ["terms-missing"] } : { questions: ["good-bank"], terms: ["terms-good"] };
  const payloads = {
    "data/curriculum.json": curriculum,
    "data/manifest.json": manifest,
    "data/terms-good.json": { terms: [{ topic: "topic-a", term: "Test term", clues: ["One", "Two", "Three"], forbidden: [] }] },
    "data/questions/good-bank.json": {
      topic: "topic-a",
      questions: [{ id: "q-1", type: "mcq", q: "Test?", options: ["A", "B", "C", "D"], answer: 0, explain: "Test explanation" }]
    }
  };
  const fetch = url => {
    const key = String(url);
    if (Object.prototype.hasOwnProperty.call(payloads, key)) {
      return Promise.resolve({ ok: true, json: () => Promise.resolve(payloads[key]) });
    }
    return Promise.resolve({ ok: false, status: 404 });
  };
  const context = {
    window: { DX }, document: { addEventListener() {}, createElement: () => ({}) }, localStorage: { getItem: () => null, setItem() {} },
    fetch, console: { warn() {}, error() {} }, Promise, Date, Math, JSON,
    setTimeout: (fn, delay) => { if (delay !== 20000) fn(); return 1; }, clearTimeout() {}
  };
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "../js/data.js"), "utf8"), context);
  return { DX, captures };
}

test("loader records failed question and term files without discarding loaded questions", async () => {
  const { DX, captures } = bootLoader();
  await DX.load();
  await DX.loadComplete;

  assert.equal(DX.questions.length, 1);
  assert.equal(DX.questions[0].id, "q-1");
  assert.equal(DX.dataLoad.complete, true);
  assert.equal(DX.dataLoad.incomplete, true);
  assert.equal(DX.dataLoad.questionFilesLoaded, 2);
  assert.deepEqual(Array.from(DX.dataLoad.questionFilesFailed, x => x.file), ["missing-bank"]);
  assert.deepEqual(Array.from(DX.dataLoad.termFilesFailed, x => x.file), ["terms-missing"]);
  assert.equal(captures.length, 2);
});

test("loader reports a complete bank when every file loads", async () => {
  const { DX } = bootLoader(false);
  await DX.load();
  await DX.loadComplete;

  assert.equal(DX.dataLoad.complete, true);
  assert.equal(DX.dataLoad.incomplete, false);
  assert.equal(DX.dataLoad.questionFilesFailed.length, 0);
  assert.equal(DX.dataLoad.termFilesFailed.length, 0);
  assert.equal(DX.questions.length, 1);
  assert.equal(DX.terms.length, 1);
});
