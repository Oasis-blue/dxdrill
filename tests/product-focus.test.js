"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const root = path.resolve(__dirname, "..");
const index = fs.readFileSync(path.join(root, "index.html"), "utf8");
const app = fs.readFileSync(path.join(root, "js/app.js"), "utf8");

test("desktop navigation keeps the six main destinations and exposes leaderboards", () => {
  const start = index.indexOf('<nav class="nav"');
  const end = index.indexOf("</nav>", start);
  const nav = index.slice(start, end);
  const destinations = Array.from(nav.matchAll(/data-nav="([^"]+)"/g)).map(match => match[1]);
  assert.deepEqual(destinations, ["home", "practice", "exam", "library", "play", "board", "account"]);
});

test("secondary class activities remain reachable through Play and mobile More", () => {
  assert.match(app, /var PLAY = \{[^}]*hall:\s*"play"/);
  assert.match(app, /\["hall",\s*"Hall mode"/);
  assert.match(app, /hall:\s*\["#play",\s*"Play"\]/);
  assert.match(index, /href="#hall" data-nav="hall"/);
  assert.match(app, /href="#board"[^>]*>Open leaderboards/);
  assert.match(app, /"polls",\s*"Class polls"/);
});

test("Home no longer presents Hall mode as a competing primary card", () => {
  const home = app.slice(0, app.indexOf("/* Play:"));
  assert.doesNotMatch(home, /<h2>Hall mode<\/h2>/);
  assert.match(home, /Start practising/);
  assert.match(home, /href="#exam"/);
});
