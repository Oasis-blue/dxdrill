"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const app = fs.readFileSync(path.join(__dirname, "../js/app.js"), "utf8");
const sw = fs.readFileSync(path.join(__dirname, "../sw.js"), "utf8");

test("all nested Play destinations keep the mobile More navigation active", () => {
  assert.match(app, /moreDisclosure\.classList\.toggle\("is-active", !!moreRoutes\[h\] \|\| PLAY\[h\] === "play"\)/);
  for (const route of ["truefalse", "competitions", "live", "cards", "debates", "studygroups", "hall"]) {
    assert.match(app, new RegExp(route + ': "play"'));
  }
});

test("mobile navigation fix invalidates the previous service-worker shell", () => {
  assert.match(sw, /var VERSION = "dxdrill-v16\.\d+"/);
});
