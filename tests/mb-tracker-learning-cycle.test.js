"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const root = path.resolve(__dirname, "..");
const read = file => fs.readFileSync(path.join(root, file), "utf8");

test("background question-bank completion re-enters tracker routes from the loading placeholder", () => {
  const app = read("js/app.js");
  assert.match(app, /var h = \(location\.hash \|\| "#home"\)\.slice\(1\)\.split\(\/\[\?\\\\\/\]\/\)\[0\]/);
  assert.match(app, /h === "practice" && DX\.practice[\s\S]*?current === DX\.practice[\s\S]*?else route\(\)/);
  assert.match(app, /h === "exam" && DX\.exam[\s\S]*?current === DX\.exam[\s\S]*?else route\(\)/);
});
test("tracker Study and Test yourself use separate DxDrill engines", () => {
  const app = read("js/app.js"), practice = read("js/practice.js"), exam = read("js/exam.js");
  assert.match(app, /routeName === "exam" \|\| params\.mode === "exam"/);
  assert.match(app, /return DX\.practiceTopics\(ids, "study", token\)/);
  assert.match(app, /return DX\.examTopics\(ids, params\.tracker, token\)/);
  assert.match(practice, /P\.mode = mode === "exam" \? "exam" : "study"/);
  assert.match(exam, /questionType: "mixed"/);
  assert.match(exam, /distribution: "balanced"/);
  assert.match(exam, /DX\.examTopics = function/);
});

test("tracker launches support setup while mapped question files are still loading", () => {
  const app = read("js/app.js"), practice = read("js/practice.js"), exam = read("js/exam.js");
  assert.ok(app.includes('h === "practice" && !DX.questions.length'));
  assert.ok(app.includes('DX.onQuestionsReady = function ()'));
  assert.ok(practice.includes('P.trackerAutoSubs = true'));
  assert.ok(practice.includes('Waiting for " + amount + " questions'));
  assert.ok(practice.includes('placeholder="e.g. 20"'));
  assert.ok(exam.includes('topics: ids, count: 20'));
  assert.ok(exam.includes("Waiting for "));
  assert.ok(exam.includes('requested > pool.length'));
});

test("study and timed exam return aggregate-only performance to the tracker", () => {
  const data = read("js/data.js"), practice = read("js/practice.js"), exam = read("js/exam.js");
  assert.match(data, /mb-tracker-results-v1/);
  assert.match(data, /window\.localStorage\.setItem\(key, JSON\.stringify\(rows\.slice\(0, 200\)\)\)/);
  assert.match(practice, /DX\.trackerBridge\.record\(P\.trackerContext/);
  assert.match(exam, /DX\.trackerBridge\.record\(E\.trackerContext/);
  assert.match(exam, /trueFalseStatements: s\.tfStatements/);
  assert.doesNotMatch(data, /selectedAnswer|answerKey/);
});

test("tracker displays returned evidence without changing manual mastery", () => {
  const html = read("mb-tracker/mb-tracker.html");
  assert.match(html, /id="sh-evidence"/);
  assert.match(html, /localStorage\.getItem\("mb-tracker-results-v1"\)\s*\|\|/);
  assert.match(html, /never change your manually selected mastery level/);
  assert.match(html, /window\.addEventListener\("storage"/);
  assert.match(html, /st\[i\]=k;save\(\)/);
});

test("tracker handoffs preserve active sessions instead of discarding them", () => {
  const practice = read("js/practice.js"), exam = read("js/exam.js");
  assert.match(practice, /P\.run && !P\.run\.done/);
  assert.match(practice, /DX\.store\.get\(KEY, null\)/);
  assert.match(exam, /E\.run && !E\.run\.done/);
  assert.match(exam, /DX\.store\.get\(KEY, null\)/);
  assert.match(practice, /trackerContext: P\.trackerContext/);
  assert.match(practice, /P\.trackerContext = s\.trackerContext \|\| DX\.store\.get\(TRACKER_KEY, null\)/);
  assert.match(practice, /DX\.store\.set\(TRACKER_KEY, P\.trackerContext\)/);
  assert.match(exam, /trackerContext: E\.trackerContext/);
  assert.match(exam, /E\.trackerContext = saved\.trackerContext \|\| DX\.store\.get\(TRACKER_KEY, null\)/);
  assert.match(exam, /DX\.store\.set\(TRACKER_KEY, E\.trackerContext\)/);
});
