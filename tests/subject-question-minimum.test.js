"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const dataDir = path.resolve(__dirname, "../data");
const curriculum = JSON.parse(fs.readFileSync(path.join(dataDir, "curriculum.json"), "utf8"));
const questionDir = path.join(dataDir, "questions");
const files = fs.readdirSync(questionDir).filter(name => name.endsWith(".json")).sort();

test("every Anatomy, Physiology and Biochemistry curriculum topic has at least 25 questions", () => {
  const targetSubjects = new Set(["anatomy", "physiology", "biochemistry"]);
  const targetTopics = [];
  for (const subject of curriculum.subjects.filter(item => targetSubjects.has(item.id))) {
    for (const area of subject.areas || []) {
      for (const topic of area.topics || []) {
        targetTopics.push({ id: topic.id, name: topic.name, subject: subject.name });
      }
    }
  }

  const counts = new Map(targetTopics.map(topic => [topic.id, 0]));
  for (const file of files) {
    const bank = JSON.parse(fs.readFileSync(path.join(questionDir, file), "utf8"));
    const fileTopic = bank.topic;
    for (const question of bank.questions || []) {
      if (String(question.type || "mcq").toLowerCase() === "tf") continue;
      const topic = question.topic || fileTopic;
      if (counts.has(topic)) counts.set(topic, counts.get(topic) + 1);
    }
  }

  const belowMinimum = targetTopics
    .map(topic => ({ ...topic, count: counts.get(topic.id) || 0 }))
    .filter(topic => topic.count < 25);

  assert.equal(targetTopics.length, 119, "curriculum subject topic inventory changed; review this coverage test");
  assert.deepEqual(
    belowMinimum,
    [],
    "topics below the 25-question minimum:\n" + belowMinimum.map(topic =>
      topic.subject + " — " + topic.name + " (" + topic.id + "): " + topic.count
    ).join("\n")
  );
});
