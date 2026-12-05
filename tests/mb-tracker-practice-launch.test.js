"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const root = path.resolve(__dirname, "..");

test("all 117 MB tracker topics have usable mapped practice targets", () => {
  const html = fs.readFileSync(path.join(root, "mb-tracker", "mb-tracker.html"), "utf8");
  const mapSource = fs.readFileSync(path.join(root, "mb-tracker", "topic-practice-map.js"), "utf8");
  const sandbox = { window: {} };
  vm.runInNewContext(mapSource, sandbox);
  const map = sandbox.window.MB_TRACKER_TOPIC_MAP;
  assert.equal(map.status, "draft_topic_mapping_not_mastery_sync");
  assert.equal(Object.keys(map.topics).length, 117);

  const match = html.match(/const D=(\[[\s\S]*?\]),S=/);
  assert.ok(match, "expected tracker topic data");
  const topics = JSON.parse(match[1]);
  const subjects = ["anatomy", "physiology", "biochemistry"];
  const curriculum = JSON.parse(fs.readFileSync(path.join(root, "data", "curriculum.json"), "utf8"));
  const manifest = JSON.parse(fs.readFileSync(path.join(root, "data", "manifest.json"), "utf8"));
  const valid = new Set();
  curriculum.subjects.forEach(s => s.areas.forEach(a => a.topics.forEach(t => valid.add(t.id))));
  let ordinal = [0, 0, 0];

  topics.forEach(topic => {
    ordinal[topic.s]++;
    const id = subjects[topic.s] + "-" + String(ordinal[topic.s]).padStart(3, "0");
    const entry = map.topics[id];
    assert.ok(entry, "missing map for " + id);
    assert.equal(entry.title, topic.t);
    assert.ok(entry.targets.length, "missing targets for " + id);
    entry.targets.forEach(target => {
      assert.ok(valid.has(target), "unknown curriculum topic " + target);
      assert.ok(manifest.questions.includes(target), "missing MCQ bank " + target);
    });
  });
  assert.deepEqual(ordinal, [54, 33, 30]);
  assert.ok(html.includes('src="topic-practice-map.js"'));
  assert.ok(html.includes("Study / review"));
  assert.ok(html.includes("Test yourself"));
  assert.ok(html.includes("does not change your tracker mastery level"));
});

test("tracker deep links select mapped banks and preserve Study versus Exam mode", () => {
  const practice = fs.readFileSync(path.join(root, "js", "practice.js"), "utf8");
  const app = fs.readFileSync(path.join(root, "js", "app.js"), "utf8");
  const sw = fs.readFileSync(path.join(root, "sw.js"), "utf8");
  assert.match(practice, /DX\.practiceTopics = function \(topicIds, mode, token\)/);
  assert.match(practice, /P\.mode = mode === "exam" \? "exam" : "study"/);
  assert.match(practice, /P\.scope = \{ kind: "custom", topicIds: ids \}/);
  assert.match(app, /!params\.tracker \|\| !params\.topics/);
  assert.match(app, /DX\.practiceTopics\(ids, "study", token\)/);
  assert.match(app, /DX\.examTopics\(ids, params\.tracker, token\)/);
  assert.match(app, /routeName === "exam" \|\| params\.mode === "exam"/);
  assert.match(sw, /var VERSION = "dxdrill-v16\.\d+"/);
  assert.match(sw, /"mb-tracker\/topic-practice-map\.js"/);
});

test("tracker mastery remains local and separate from practice attempts", () => {
  const html = fs.readFileSync(path.join(root, "mb-tracker", "mb-tracker.html"), "utf8");
  assert.ok(html.includes('KEY="mb-tracker-v1"'));
  assert.ok(html.includes('"mb-exam"'));
  assert.ok(!html.includes("supabase"));
  assert.ok(!html.includes("DX.record"));
});
