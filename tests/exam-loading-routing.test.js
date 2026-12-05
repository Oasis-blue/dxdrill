"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const app = fs.readFileSync(path.join(__dirname, "../js/app.js"), "utf8");
const sw = fs.readFileSync(path.join(__dirname, "../sw.js"), "utf8");

test("exam opens as soon as the first usable MCQ or T/F bank arrives", () => {
  assert.match(app, /h === "exam" && DX\.loadingQuestions && \(trackerExamLaunch \|\| !\(DX\.questions\.length \|\| DX\.tfStems\.length\)\)/);
  assert.match(app, /trackerExamLaunch = h === "exam" && .*tracker=/);
  assert.match(app, /else if \(h === "exam" && DX\.exam\)/);
  assert.match(app, /current === DX\.exam && DX\.exam\.refreshProgress/);
});

test("exam is routed when content completes even if its module was never rendered", () => {
  assert.match(app, /if \(current === DX\.exam && DX\.exam\.refreshProgress\) DX\.exam\.refreshProgress\(\);\s*else route\(\);/);
});

test("exam loading fix invalidates the previous service-worker shell", () => {
  assert.match(sw, /var VERSION = "dxdrill-v16\.\d+"/);
});
