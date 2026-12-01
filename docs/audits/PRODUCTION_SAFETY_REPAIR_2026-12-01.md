# DxDrill production-safety repair — 1 December 2026

## Scope

This repair branch is based on `main` at `865ba88984c292746c217523c7c4266d06031e8f`. It is deliberately isolated from the live branch. No production Supabase query, write, reset, or migration has been executed as part of this work.

The goal is to improve content availability and attempt-sync integrity without changing existing student accounts, answer history, class membership, library records, or published content.

## Repairs in this branch

### Content manifest

- Registered `se-pharyngeal-apparatus` in the question manifest.
- Registered `terms-pn-fluid-and-electrolyte-balance`, `terms-pp-puberty`, and `terms-se-pharyngeal-apparatus` in the term manifest.
- The pharyngeal-apparatus bank's 30 MCQs remain `verified: false`. Registration makes them loadable; it does not certify their academic accuracy.
- Added a regression test that checks every question and term bank file against the manifest and confirms that each manifest entry resolves to valid JSON with the expected array.

### Content-load diagnostics

- The loader now records failed question and term files, including curriculum topic-mapping failures.
- It captures diagnostics and distinguishes a complete load from an incomplete one.
- The app no longer announces successful loading when one or more content files failed. It displays a warning while keeping successfully loaded content available.
- Added tests for both complete and incomplete bank loading.

### MCQ and T/F attempt sync

- MCQ attempts now receive stable per-attempt IDs. Repeated attempts at the same question with the same result are retained as separate attempts.
- The MCQ pending queue is no longer deduplicated by question/result or truncated to the last 500 entries.
- New MCQ uploads use the `record_mcq_attempts` RPC. A unique partial index on `(user_id, attempt_id)` makes a retry safe if the server committed an attempt but the browser did not receive the response.
- Existing answer rows are retained. The new `attempt_id` column is nullable, so older app versions can continue their existing direct inserts during the transition.
- T/F pending attempts are no longer truncated to the last 500 entries. Both queues report local-storage write failures rather than silently pretending an attempt was saved, including failures to clear a queue after the server has accepted its attempts.
- The account progress panel now shows pending MCQ sync and offers a retry action, alongside the existing T/F sync status.

### Learning Library practice previews

- Added an explicit note that approved derivative questions in the learner library are quick previews; their answers are not saved to account progress or learning analytics. This avoids implying that these preview interactions are tracked practice sessions.

### Database migration

`supabase/update-42.sql` is additive and safe to rerun. It:
- Adds a nullable `attempt_id` column to `public.answers`.
- Adds a partial unique index for non-null attempt IDs.
- Adds an authenticated, narrowly scoped `SECURITY DEFINER` RPC that validates and inserts attempts with conflict-safe retry behaviour.
- Does not update or delete historical answer rows.

Apply update 42 to the live database **before** deploying this branch. Do not run the migration from this audit or from a browser. Take or confirm a current database backup before applying any production migration.

### Release and test workflow

- Added a general pull-request/main GitHub Actions workflow that runs every Node test, including error diagnostics and the new content/sync regression tests.
- Bumped the app and service-worker cache version to 15.12 so installed clients fetch the repaired scripts after release.
- Corrected README migration guidance. In particular, update 39 is a one-off U20 Anatomy MB content correction and should only be run when its specifically tagged collection exists.
- Refreshed the T/F audit's unverified count to 409.

## Verification

At the time of this report:
- The full Node test suite passed: 29 tests, 0 failures, including syntax checks for every application JavaScript file and a check that fresh-install setup contains the update-42 MCQ sync capability.
- The visual-intake validation workflow passed.
- The tests run in GitHub Actions against the repair branch.
- The live app, live Supabase schema, and live student records have not been inspected or changed as part of this repair. Production smoke testing remains necessary after the migration and release.

## Controlled release sequence

1. Keep this PR unmerged while reviewing the final diff and CI checks.
2. Take or confirm a current Supabase backup.
3. In Supabase SQL Editor, apply `supabase/update-42.sql` once. Do not rerun updates 1–41; the existing live database has already received them.
4. Confirm update 42 completes successfully.
5. Merge the reviewed PR and allow the normal GitHub Pages deployment to complete.
6. Smoke-test with an admin/test account: sign in, complete one MCQ attempt, confirm synced progress, complete one T/F attempt, and confirm synced progress.
7. Test offline practice, reconnect, and confirm pending attempts clear after successful sync. Verify existing student accounts and historical progress remain present.
8. Ask one or two students to refresh and confirm practice still works before announcing the update to the full cohort.

Do not ask students to clear site data or reinstall the app as part of this release. Do not reset Supabase tables or accounts.

## Remaining verification limits

- No live Supabase data or schema introspection was performed; the user reports that updates 1–41 have already been applied.
- No production deployment has been made.
- A successful test suite is not a substitute for the post-release smoke test on the real hosted app and database.
