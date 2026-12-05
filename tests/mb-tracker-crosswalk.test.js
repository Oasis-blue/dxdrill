"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const root = path.resolve(__dirname, "..");

test("Anatomy MB tracker crosswalk covers every Anatomy tracker topic with valid curriculum IDs", () => {
  const html = fs.readFileSync(path.join(root, "mb-tracker", "mb-tracker.html"), "utf8");
  const match = html.match(/const D=(\[[\s\S]*?\]),S=/);
  assert.ok(match, "expected the tracker topic array");
  const trackerTopics = JSON.parse(match[1]).filter(topic => topic.s === 0);
  const crosswalk = JSON.parse(fs.readFileSync(
    path.join(root, "mb-tracker", "topic-crosswalk-anatomy.draft.json"), "utf8"
  ));
  const curriculum = JSON.parse(fs.readFileSync(path.join(root, "data", "curriculum.json"), "utf8"));
  const manifest = JSON.parse(fs.readFileSync(path.join(root, "data", "manifest.json"), "utf8"));
  const anatomy = curriculum.subjects.find(subject => subject.id === "anatomy");
  const validIds = new Set(anatomy.areas.flatMap(area => area.topics.map(topic => topic.id)));
  const questionBanks = new Set(manifest.questions);

  assert.equal(crosswalk.status, "anatomy_draft_for_review");
  assert.equal(crosswalk.topics.length, trackerTopics.length);
  assert.equal(crosswalk.topics.length, 54);
  assert.equal(crosswalk.topics.filter(topic => topic.high_yield).length, 29);
  assert.equal(new Set(crosswalk.topics.map(topic => topic.tracker_topic_id)).size, 54);

  crosswalk.topics.forEach((topic, index) => {
    assert.equal(topic.topic, trackerTopics[index].t);
    assert.equal(topic.group, trackerTopics[index].g);
    assert.equal(topic.high_yield, trackerTopics[index].h === 1);
    assert.ok(topic.dxdrill_topics.length > 0, topic.topic + " should have an explicit mapping or review target");
    topic.dxdrill_topics.forEach(target => {
      assert.ok(validIds.has(target.id), "unknown Anatomy curriculum ID: " + target.id);
      assert.equal(target.question_bank, questionBanks.has(target.id));
    });
  });

  assert.equal(crosswalk.summary.topics_with_all_target_question_banks, 53);
  assert.equal(crosswalk.summary.topics_with_partial_target_bank_coverage, 1);
  assert.equal(crosswalk.summary.topics_without_target_question_banks, 0);
  assert.ok(crosswalk.rules.some(rule => rule.includes("No mastery progress is synchronized")));
});
