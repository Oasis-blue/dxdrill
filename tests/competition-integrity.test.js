"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const root = path.resolve(__dirname, "..");
const setup = fs.readFileSync(path.join(root, "supabase/setup.sql"), "utf8");
const migration = fs.readFileSync(path.join(root, "supabase/update-52.sql"), "utf8");
const migration53 = fs.readFileSync(path.join(root, "supabase/update-53.sql"), "utf8");
const migration55 = fs.readFileSync(path.join(root, "supabase/update-55.sql"), "utf8");
const migration56 = fs.readFileSync(path.join(root, "supabase/update-56.sql"), "utf8");
const migration57 = fs.readFileSync(path.join(root, "supabase/update-57.sql"), "utf8");
const comps = fs.readFileSync(path.join(root, "js/comps.js"), "utf8");
const rooms = fs.readFileSync(path.join(root, "js/rooms.js"), "utf8");
const readme = fs.readFileSync(path.join(root, "README.md"), "utf8");

test("fresh setup contains the exact competition-integrity migration", () => {
  assert.ok(setup.includes(migration.trim()));
  assert.match(setup, /Begin update 52/);
  assert.ok(setup.includes(migration53.trim()));
  assert.match(setup, /Begin update 53/);
  assert.ok(setup.includes(migration55.trim()));
  assert.ok(setup.includes(migration56.trim()));
  assert.ok(setup.includes(migration57.trim()));
  assert.match(setup, /Begin update 57/);
  assert.match(setup, /Begin update 56/);
  assert.match(setup, /Begin update 55/);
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

test("answer review defaults to close-only and can be enabled per challenge without opening the leaderboard", () => {
  assert.match(migration55, /review_while_open boolean not null default false/i);
  assert.match(migration55, /c\.review_while_open[\s\S]*?e\.finished_at is not null/i);
  assert.match(migration55, /drop function if exists public\.admin_create_competition/i);
  assert.match(migration55, /p_review_while_open boolean default false/i);
  assert.match(migration55, /admin_daily_challenge_analytics/i);
  assert.match(comps, /p_review_while_open: reviewOpen/i);
  assert.match(comps, /admin_daily_challenge_analytics/i);
  assert.match(comps, /admin_create_competition_multi/);
  assert.match(comps, /review_while_open/i);
  assert.match(comps, /Allow students to review their own answers immediately after finishing/i);
  assert.match(comps, /Review my answers/i);
  assert.match(setup, /results not open/i);
  assert.match(setup, /closes_at <= now\(\)/i);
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

test("admin can inspect and safely edit unused pool questions and rename pools", () => {
  assert.match(migration56, /admin_comp_pool_questions/);
  assert.match(migration56, /admin_update_comp_question/);
  assert.match(migration56, /admin_rename_comp_pool/);
  assert.match(migration56, /competition_entries[\s\S]*?any\(e\.qids\)/i);
  assert.match(comps, /data-act="poolview"/);
  assert.match(comps, /data-act="qsave"/);
  assert.match(comps, /data-act="poolrename"/);
});

test("competition edit validates the live datetime-local values before updating", () => {
  assert.match(comps, /var openEl = document\.getElementById\("cf-open"\), closeEl = document\.getElementById\("cf-close"\)/);
  assert.match(comps, /Date\.parse\(eo\)/);
  assert.match(comps, /Date\.parse\(ec\)/);
  assert.match(comps, /closeMs <= openMs/);
  assert.match(comps, /new Date\(openMs\)\.toISOString\(\)/);
  assert.match(comps, /new Date\(closeMs\)\.toISOString\(\)/);
  assert.match(comps, /var name = String\(field\("cf-name", ef\["cf-name"\] \|\| ""\)\)\.trim\(\)/);
  assert.match(comps, /p_name: name/);
  assert.match(comps, /var poolInputs = document\.querySelectorAll\("\[data-pool-choice\]:checked"\)/);
  assert.match(comps, /var reviewEl = document\.getElementById\("cf-review-open"\)/);
});


test("multi-pool competitions draw from the union of selected pools and preserve legacy competitions", () => {
  assert.match(migration57, /add column if not exists pools text\[\]/i);
  assert.doesNotMatch(migration57, /^as \$(?!\$)|^\$(?!\$);?$/m, "PL/pgSQL function bodies must use valid dollar-quote delimiters");
  assert.match(migration57, /set pools = array\[pool\]/i);
  assert.match(migration57, /cq\.pool = any\(coalesce\(c\.pools, array\[c\.pool\]\)\)/i);
  assert.match(migration57, /admin_create_competition_multi/);
  assert.match(migration57, /admin_update_competition_multi/);
  assert.match(migration57, /select count\(\*\)[\s\S]*?cq\.pool = any\(pool_names\)/i);
  assert.match(migration57, /competition_questions_pool_guard/);
  assert.match(migration57, /_sync_legacy_competition_pool/);
  assert.match(migration57, /before insert or update of pool, pools on public\.competitions/i);
  assert.match(migration57, /public\._competition_pool_is_locked\(p_pool\)/i);
  assert.match(comps, /admin_create_competition_multi/);
  assert.match(comps, /admin_update_competition_multi/);
  assert.match(comps, /p_pools:/);
});

test("admin pool lists are collapsible and searchable, and pool selection supports multiple choices", () => {
  assert.match(comps, /<details class="pool-manager">/);
  assert.match(comps, /id="pool-search"/);
  assert.match(comps, /data-pool-search=/);
  assert.match(comps, /id="cf-pool-search"/);
  assert.match(comps, /data-pool-choice/);
  assert.match(comps, /Whole bank/);
  assert.match(comps, /pools selected/);
});

test("scheduled competitions can be edited only before any student attempts", () => {
  assert.match(migration56, /admin_update_competition/);
  assert.match(migration56, /competition_entries where competition_id = p_id/i);
  assert.match(migration56, /Its question pool, timing and question count can no longer be edited/i);
  assert.match(comps, /data-act="cedit"/);
  assert.match(comps, /cupdate/);
});
