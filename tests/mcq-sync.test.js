"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const root = path.resolve(__dirname, "..");
const cloud = fs.readFileSync(path.join(root, "js/cloud.js"), "utf8");
const migration = fs.readFileSync(path.join(root, "supabase/update-42.sql"), "utf8");
const setup = fs.readFileSync(path.join(root, "supabase/setup.sql"), "utf8");

test("cloud sync client remains syntactically valid", () => {
  assert.doesNotThrow(() => new vm.Script(cloud));
});

test("MCQ attempts retain individual IDs and are not collapsed or capped by question/result", () => {
  assert.match(cloud, /function newMcqAttemptId\(\)/);
  assert.match(cloud, /record_mcq_attempts/);
  assert.match(cloud, /attempt_id: newMcqAttemptId\(\)/);
  assert.doesNotMatch(cloud, /seen\[x\.id\s*\+\s*["']\|["']\s*\+\s*x\.ok\]/);
  assert.doesNotMatch(cloud, /DX\.store\.set\("dx\.(pending|tf\.pending)",\s*q\.slice\(-500\)\)/);
});

test("MCQ sync migration is additive and retry-idempotent", () => {
  assert.match(migration, /add column if not exists attempt_id text/i);
  assert.match(migration, /create unique index if not exists answers_user_attempt_unique/i);
  assert.match(migration, /on conflict \(user_id, attempt_id\)/i);
  assert.match(migration, /security definer/i);
  assert.match(migration, /revoke all on function public\.record_mcq_attempts/i);
  assert.match(migration, /grant execute on function public\.record_mcq_attempts\(jsonb\) to authenticated/i);
});

test("fresh-install setup includes the same MCQ sync capability as update 42", () => {
  assert.match(setup, /add column if not exists attempt_id text/i);
  assert.match(setup, /create unique index if not exists answers_user_attempt_unique/i);
  assert.match(setup, /create or replace function public\\.record_mcq_attempts\\(p_rows jsonb\\)/i);
  assert.match(setup, /grant execute on function public\\.record_mcq_attempts\\(jsonb\\) to authenticated/i);
});
