"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const root = path.resolve(__dirname, "..");
const read = (file) => fs.readFileSync(path.join(root, file), "utf8");
test("shared loading UI is accessible, reusable and deliberately indeterminate", () => {
  const js = read("js/data.js"), css = read("css/style.css");
  assert.match(js, /DX\.loadingHtml = function/);
  assert.match(js, /aria-live="polite"/);
  assert.match(css, /\.dx-loading-mark/);
  assert.match(css, /\.dx-skeleton-row/);
  assert.match(css, /prefers-reduced-motion:reduce/);
});
test("student and social pages use shared loading feedback", () => {
  for (const file of ["js/app.js","js/spotter.js","js/comps.js","js/polls.js","js/debates.js","js/study-groups.js","js/screen.js"]) assert.match(read(file), /DX\.loadingHtml|dx-screen-loading/, file);
});
test("account, leaderboard and admin loading states use shared feedback", () => {
  const cloud=read("js/cloud.js"), features=read("js/features.js");
  assert.match(cloud,/Loading your learning progress/); assert.match(cloud,/Loading student leaderboard/); assert.match(cloud,/Loading reported questions/);
  assert.match(features,/Loading visitor statistics/); assert.match(features,/Loading activity/);
  assert.match(read("js/wrapped.js"),/Preparing your learning story/);
  assert.match(read("js/library.js"),/Loading the learning library/);
  assert.match(read("js/comps.js"),/Loading Daily Challenge analytics/);
  assert.match(cloud,/Loading incident analytics/);
  assert.match(read("js/cards.js"),/Loading flashcards/);
  assert.match(read("js/reminders.js"),/Loading reminder settings/);
  assert.match(read("js/library-media.js"),/Loading question images/);
});
test("service worker cache is bumped for the loading UI assets", () => assert.match(read("sw.js"),/var VERSION = "dxdrill-v16\\.\\d+"/));
