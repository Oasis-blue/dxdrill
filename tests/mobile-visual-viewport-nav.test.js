"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const app = fs.readFileSync(path.join(__dirname, "../js/app.js"), "utf8");
const css = fs.readFileSync(path.join(__dirname, "../css/style.css"), "utf8");
const sw = fs.readFileSync(path.join(__dirname, "../sw.js"), "utf8");

test("mobile fixed navigation follows both axes of the visible visual viewport", () => {
  assert.match(app, /vv\.offsetLeft/);
  assert.match(app, /window\.innerWidth - \(vv\.offsetLeft \+ vv\.width\)/);
  assert.match(app, /window\.innerHeight - \(vv\.offsetTop \+ vv\.height\)/);
  assert.match(app, /visualViewport\.addEventListener\("resize", syncMobileViewport\)/);
  assert.match(app, /visualViewport\.addEventListener\("scroll", syncMobileViewport\)/);
  assert.match(css, /\.mobile-nav\{[^}]*var\(--dx-vv-left-gap,0px\)/);
  assert.match(css, /\.mobile-nav\{[^}]*var\(--dx-vv-right-gap,0px\)/);
  assert.match(css, /\.mobile-nav\{[^}]*var\(--dx-vv-bottom-gap,0px\)/);
  assert.match(css, /\.mobile-more-menu\{[^}]*var\(--dx-vv-left-gap,0px\)/);
  assert.match(css, /html,body\{overflow-x:clip\}/);
});

test("visual viewport positioning invalidates the previous service-worker cache", () => {
  assert.match(sw, /var VERSION = "dxdrill-v16\.\d+"/);
});
