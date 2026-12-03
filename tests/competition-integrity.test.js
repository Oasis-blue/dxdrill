"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const root = path.resolve(__dirname, "..");
const setup = fs.readFileSync(path.join(root, "supabase/setup.sql"), "utf8");
const migration = fs.readFileSync(path.join(root, "supabase/update-52.sql"), "utf8");
const migration53 = fs.readFileSync(path.join(root, "supabase/update-53.sql"), "utf8");
const comps = fs.readFileSync(path.join(root, "js/comps.js"), "utf8");
const rooms = fs.readFileSync(path.join(root, "js/rooms.js"), "utf8");
const readme = fs.readFileSync(path.join(root, "README.md"), "utf8");

test("fresh setup contains the exact competition-integrity migration", () => {
  assert.ok(setup.includes(migration.trim()));
  assert.match(setup, /Begin update 52/);
  assert.ok(setup.includes(migration53.trim()));
  assert.match(setup, /Begin update 53/);
  assert.match(readme, /update 52 \(competition question-bank integrity and input validation\)/);
});

test("competition bank is not directly readable by students", () => {
  assert.match(setup, /alter table public\.competition_questions enable row level security/i);
  assert.match(setup, /revoke all on public\.competition_questions, public\.competitions, public\.competition_entries, public\.competition_answers from anon, authenticated/i);
  assert.match(setup, /grant select on public\.competitions to authenticated/i);
  assert.match(setup, /grant select \(id, competition_id, user_id, current_idx, started_at, finished_at\) on public\.competition_entries to authenticated/i);
});

test("timed competition answers are marked against the protected bank", () => {
  assert.match(migration, /set search_path = pg_catalog, public, pg_temp/i);
  assert.match(migration, /perform pg_advisory_xact_lock\(62026, 52\)/i);
  assert.match(migration, /select cq\.answer into ans[\s\S]*?from public\.competition_questions/i);
  assert.match(migration, /select \* into e from public\.competition_entries where id = e\.id for update/i);
  assert.match(migration, /p_choice not between -1 and 3/i);
  assert.match(migration, /now\(\) <= e\.deadline_at \+ interval '1 second'/i);
});

test("question pools and used question IDs are protected from destructive edits", () => {
  assert.match(migration, /c\.closes_at > now\(\)[\s\S]*?c\.pool is null or c\.pool = pl/i);
  assert.match(migration, /qid = any\(e\.qids\)/i);
  assert.match(migration, /Use a new ID so historical results remain accurate/i);
  assert.match(migration, /Keep it to preserve result reviews/i);
  assert.match(migration, /pg_advisory_xact_lock\(62026, 52\)/i);
});

test("student results and answer review remain closed until the competition closes", () => {
  assert.match(setup, /results not open/i);
  assert.match(setup, /closes_at <= now\(\)/i);
  assert.match(comps, /Question IDs used in past attempts are preserved for review/i);
  assert.match(comps, /Results open when the competition closes/i);
});

test("Live Room answers are membership-checked, timed and server-marked", () => {
  assert.match(migration, /if p_choice not between 0 and 3 then raise exception 'invalid choice'/i);
  assert.match(migration, /not exists[\s\S]*?from public\.room_players[\s\S]*?user_id = auth\.uid\(\)/i);
  assert.match(migration, /select answer into ans[\s\S]*?from public\.room_questions/i);
  assert.match(migration, /on conflict do nothing/i);
  assert.match(rooms, /rpc\("room_answer"/i);
});

test("README distinguishes motivational practice points from server-marked competitions", () => {
  assert.match(readme, /Practice points and practice leaderboards remain client-submitted/i);
  assert.match(readme, /Timed competitions and Live Rooms are server-marked/i);
});

test("competition imports preserve option order and reject malformed or duplicate questions", () => {
  assert.match(migration53, /array_agg\(value order by ord\)/i);
  assert.match(migration53, /appears more than once in this import/i);
  assert.match(migration53, /options must all be text/i);
  assert.match(migration53, /contains an empty option/i);
  assert.match(migration53, /four distinct options/i);
});

test("competition creation and deletion preserve the integrity of historical attempts", () => {
  assert.match(migration53, /admin_create_competition[\s\S]*?pg_advisory_xact_lock\(62026, 52\)/i);
  assert.match(migration53, /admin_delete_competition[\s\S]*?participant attempts[\s\S]*?preserve scores and answer reviews/i);
  assert.match(migration53, /opens_at = least\(opens_at, now\(\) - interval '1 second'\)[\s\S]*?closes_at = now\(\)/i);
  assert.match(readme, /update 53 \(ordered option preservation, duplicate-import rejection/i);
});
