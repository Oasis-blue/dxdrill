"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const root = path.resolve(__dirname, "..");
const subjects = [
  { id: "anatomy", trackerIndex: 0, count: 54, highYield: 29, file: "topic-crosswalk-anatomy.draft.json" },
  { id: "physiology", trackerIndex: 1, count: 33, highYield: 17, file: "topic-crosswalk-physiology.draft.json" },
  { id: "biochemistry", trackerIndex: 2, count: 30, highYield: 18, file: "topic-crosswalk-biochemistry.draft.json" }
];

test("MB tracker crosswalks preserve all 117 tracker entries and use valid stable curriculum IDs", () => {
  const html = fs.readFileSync(path.join(root, "mb-tracker", "mb-tracker.html"), "utf8");
  const match = html.match(/const D=(\[[\s\S]*?\]),S=/);
  assert.ok(match, "expected the tracker topic array");
  const trackerTopics = JSON.parse(match[1]);
  const curriculum = JSON.parse(fs.readFileSync(path.join(root, "data", "curriculum.json"), "utf8"));
  const manifest = JSON.parse(fs.readFileSync(path.join(root, "data", "manifest.json"), "utf8"));
  const validTopics = new Map();
  curriculum.subjects.forEach(subject => subject.areas.forEach(area => area.topics.forEach(topic => {
    validTopics.set(topic.id, { subject: subject.id, name: topic.name });
  })));
  const questionBanks = new Set(manifest.questions);
  const termBanks = new Set(manifest.terms);
  let total = 0;

  subjects.forEach(config => {
    const sourceTopics = trackerTopics.filter(topic => topic.s === config.trackerIndex);
    const crosswalk = JSON.parse(fs.readFileSync(
      path.join(root, "mb-tracker", config.file), "utf8"
    ));
    assert.equal(sourceTopics.length, config.count);
    assert.equal(crosswalk.topics.length, config.count);
    assert.equal(crosswalk.topics.filter(topic => topic.high_yield).length, config.highYield);
    assert.equal(new Set(crosswalk.topics.map(topic => topic.tracker_topic_id)).size, config.count);
    assert.ok(crosswalk.status.includes("_draft_for_review"));

    crosswalk.topics.forEach((topic, index) => {
      assert.equal(topic.topic, sourceTopics[index].t);
      assert.equal(topic.group, sourceTopics[index].g);
      assert.equal(topic.high_yield, sourceTopics[index].h === 1);
      assert.ok(topic.dxdrill_topics.length > 0, topic.topic + " must have a mapping or explicit review target");
      topic.dxdrill_topics.forEach(target => {
        assert.ok(validTopics.has(target.id), "unknown curriculum ID: " + target.id);
        assert.equal(target.subject, validTopics.get(target.id).subject);
        assert.equal(target.question_bank, questionBanks.has(target.id));
        assert.equal(target.term_bank, termBanks.has("terms-" + target.id) || termBanks.has(target.id));
      });
    });

    assert.equal(crosswalk.summary.tracker_topics, config.count);
    assert.equal(crosswalk.summary.high_yield, config.highYield);
    assert.equal(crosswalk.summary.topics_with_all_target_question_banks, config.count);
    assert.equal(crosswalk.summary.topics_without_target_question_banks, 0);
    assert.ok(crosswalk.rules.some(rule => rule.includes("does not synchronize") || rule.includes("does not synchronize mastery")));
    total += crosswalk.topics.length;
  });

  assert.equal(total, 117);
});
