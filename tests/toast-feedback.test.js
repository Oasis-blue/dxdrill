"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const root = path.resolve(__dirname, "..");
const read = (file) => fs.readFileSync(path.join(root, file), "utf8");

test("toast system supports visible success, error, warning and info feedback", () => {
  const js = read("js/streak.js");
  const css = read("css/style.css");
  assert.match(js, /\["loading", "success", "error", "warning", "info"\]/);
  assert.match(js, /item\.kind === "error" \? "alert" : "status"/);
  assert.match(js, /Something went wrong/);
  assert.match(css, /\.dxtoast--error/);
  assert.match(css, /\.dxtoast--warning/);
  assert.match(css, /\.dxtoast--info/);
});

test("account operations surface asynchronous success and failure through toasts", () => {
  const js = read("js/cloud.js");
  assert.match(js, /if \(C\.msg && DX\.toast\) DX\.toast\(C\.msg, "success"\)/);
  assert.match(js, /DX\.toast\(C\.err, "error"\)/);
});

test("competition actions and edit validation surface feedback through toasts", () => {
  const js = read("js/comps.js");
  assert.match(js, /if \(K\.msg && DX\.toast\) DX\.toast\(K\.msg, "success"\)/);
  assert.match(js, /DX\.toast\(K\.err, "error"\)/);
  assert.match(js, /Competition name must contain 3 to 80 characters\."[\s\S]{0,100}DX\.toast\(K\.err, "error"\)/);
});

test("service worker cache version is bumped for the feedback update", () => {
  const sw = read("sw.js");
  assert.match(sw, /var VERSION = "dxdrill-v16\.\d+"/);
});

test("study groups surface action results and validation errors as toasts", () => {
  const js = read("js/study-groups.js");
  assert.match(js, /function notify\(message, kind\)/);
  assert.match(js, /notify\(state\.message\)/);
  assert.match(js, /notify\(state\.error, "error"\)/);
});

test("poll, debate and admin feature actions surface feedback as toasts", () => {
  const polls = read("js/polls.js");
  const debates = read("js/debates.js");
  const features = read("js/features.js");
  assert.match(polls, /DX\.toast\(P\.msg || "Done\.", "success"\)/);
  assert.match(polls, /DX\.toast\(P\.err, "error"\)/);
  assert.match(debates, /DX\.toast\("Done\.", "success"\)/);
  assert.match(debates, /DX\.toast\(D\.err, "error"\)/);
  assert.match(features, /DX\.toast\("Settings saved\.", "success"\)/);
  assert.match(features, /DX\.toast\(F\.err, "error"\)/);
});

test("feedback, live rooms and reminder actions surface failures as toasts", () => {
  const feedback = read("js/feedback.js");
  const rooms = read("js/rooms.js");
  const reminders = read("js/reminders.js");
  assert.match(feedback, /DX\.toast\(K\.err, "error"\)/);
  assert.match(rooms, /DX\.toast\(R\.err, "error"\)/);
  assert.match(reminders, /DX\.toast\(R\.error, "error"\)/);
});
