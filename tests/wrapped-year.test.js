"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const root = path.resolve(__dirname, "..");
const read = (file) => fs.readFileSync(path.join(root, file), "utf8");

test("Annual Wrapped reads the admin-selected year and requests that year's private recap", () => {
  const wrapped = read("js/wrapped.js");
  assert.match(wrapped, /rpc\("wrapped_current_year"\)/);
  assert.match(wrapped, /rpc\("my_wrapped", \{ p_year: W\.year, p_map: topicMap\(\) \}\)/);
  assert.match(wrapped, /new Date\(Number\(d\.year \|\| W\.year\), 11, 31/);
  assert.match(wrapped, /DXDRILL WRAPPED · '\+\(W\.year \|\| 2026\)/);
});

test("Wrapped database migration scopes both MCQ and T/F activity to the requested calendar year", () => {
  const sql = read("supabase/update-58.sql");
  assert.match(sql, /create or replace function public\.my_wrapped\(p_year integer, p_map jsonb/);
  assert.equal((sql.match(/make_timestamptz\(p_year,1,1,0,0,0,'UTC'\)/g) || []).length, 2);
  assert.equal((sql.match(/make_timestamptz\(p_year\+1,1,1,0,0,0,'UTC'\)/g) || []).length, 2);
  assert.match(sql, /'year',p_year/);
  assert.match(sql, /grant execute on function public\.my_wrapped\(integer,jsonb\) to authenticated/);
});

test("Admin can choose a validated Wrapped year independently of the visibility switch", () => {
  const features = read("js/features.js");
  const sql = read("supabase/update-58.sql");
  assert.match(features, /\["wrapped_year", "Annual Wrapped year", 2100\]/);
  assert.match(features, /s\[0\] === "wrapped_year" \? 2026 : 1/);
  assert.match(sql, /insert into public\.site_settings \(key,val\) values \('wrapped_year',2026\)/);
  assert.match(sql, /if p_val < 2026 or p_val > 2100 then raise exception 'Wrapped year must be between 2026 and 2100'/);
  assert.match(sql, /create or replace function public\.admin_set_setting/);
  assert.match(sql, /elsif p_key='wrapped_year' then/);
  assert.match(features, /admin_set_feature/);
});

test("Fresh database setup includes the same Annual Wrapped migration", () => {
  const setup = read("supabase/setup.sql");
  assert.match(setup, /Begin update 58: year-selectable Annual Wrapped/);
  assert.match(setup, /create or replace function public\.wrapped_current_year/);
});
