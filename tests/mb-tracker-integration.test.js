"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const root = path.resolve(__dirname, "..");
const trackerPath = path.join(root, "mb-tracker", "mb-tracker.html");

test("MB tracker is reachable from desktop and mobile navigation and cached offline", () => {
  const index = fs.readFileSync(path.join(root, "index.html"), "utf8");
  const sw = fs.readFileSync(path.join(root, "sw.js"), "utf8");
  const href = 'href="mb-tracker/mb-tracker.html"';
  assert.ok(index.includes(href), "expected a tracker link in the app shell");
  assert.ok(index.includes("MB Exam Tracker"), "expected a descriptive mobile-menu entry");
  assert.ok(sw.includes('"mb-tracker/mb-tracker.html"'), "expected tracker in the service-worker shell");
  assert.match(sw, /var VERSION = "dxdrill-v16\.\d+"/);
});

test("standalone tracker retains its topic data, storage isolation and valid inline JavaScript", () => {
  const html = fs.readFileSync(trackerPath, "utf8");
  assert.match(html, /<title>MB Exam Tracker<\/title>/);
  assert.ok(html.includes('KEY="mb-tracker-v1"'));
  assert.ok(html.includes('"mb-exam"'));
  assert.ok(html.includes("Get my code"));
  assert.ok(html.includes("Restore from code"));
  assert.ok(html.includes('href="../index.html"'), "expected a return link to DxDrill");
  assert.ok(html.includes('id="toTop"'), "expected a back-to-top control");
  assert.ok(!html.includes('href="#top"'), "back-to-top must not be placed in the page header");
  assert.match(html, /toTop\.hidden=window\.scrollY<320/, "back-to-top should only appear after scrolling");
  assert.ok(html.includes('toTop.onclick=()=>window.scrollTo({top:0,behavior:"smooth"})'), "expected the back-to-top control to scroll smoothly");

  const match = html.match(/const D=(\[[\s\S]*?\]),S=/);
  assert.ok(match, "expected the tracker topic array");
  const topics = JSON.parse(match[1]);
  assert.equal(topics.length, 117);
  assert.deepEqual(
    [0, 1, 2].map(subject => topics.filter(topic => topic.s === subject).length),
    [54, 33, 30]
  );
  assert.equal(topics.filter(topic => topic.h === 1).length, 64);
  assert.equal(new Set(topics.map(topic => topic.s + "|" + topic.t)).size, topics.length);
  assert.ok(topics.every(topic =>
    [0, 1, 2].includes(topic.s) &&
    typeof topic.g === "string" && typeof topic.t === "string" &&
    (topic.h === 0 || topic.h === 1) && Number.isFinite(topic.d)
  ));

  const scripts = [...html.matchAll(/<script>([\s\S]*?)<\/script>/g)];
  assert.equal(scripts.length, 1);
  assert.doesNotThrow(() => new vm.Script(scripts[0][1], { filename: "mb-tracker.html" }));
});
