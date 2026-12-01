"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

test("every application JavaScript file parses", () => {
  const directory = path.resolve(__dirname, "../js");
  const files = fs.readdirSync(directory).filter(name => name.endsWith(".js")).sort();
  assert.ok(files.length > 0, "expected application JavaScript files");
  for (const file of files) {
    const source = fs.readFileSync(path.join(directory, file), "utf8");
    assert.doesNotThrow(() => new vm.Script(source, { filename: file }), file + " must parse");
  }
});
