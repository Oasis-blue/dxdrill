# Structured learning library — Run 4

Run 4 adds the first admin/content-editor interface on top of the schema created by `supabase/update-35.sql`.

## What is included

- `js/library.js` provides the structured library workspace inside Account for platform admins and appointed content editors.
- Platform admins can search registered members and appoint/revoke content-editor access through the existing `admin_set_library_content_editor` RPC.
- `supabase/update-36.sql` adds an admin-only RPC to list active content editors. The assignment table remains inaccessible to direct client queries.
- Editors can create draft collections using the canonical types: `mb`, `incourse`, `other_assessment`, and `pbl`.
- Editors can add original source items as drafts and map them to existing MDCN subject/topic IDs.
- Platform admins alone can record rights clearance. Publishing a collection requires cleared rights, a recorded basis, and the shared authenticated audience.
- Source items can be published only after their parent collection is visible.
- No source content is copied into the live MCQ/True-False bank. Derivative authoring/review and answer/rubric editing remain subsequent work.

## Install

1. Confirm `supabase/update-35.sql` has completed successfully.
2. Run `supabase/update-36.sql` once in Supabase SQL Editor.
3. Deploy the branch containing the updated `index.html`, `js/cloud.js`, `js/library.js`, and `css/style.css`.

## Smoke test

1. Sign in as a platform admin and open Account.
2. Confirm the Structured learning library section appears.
3. Search for a non-admin member and appoint them as a content editor.
4. Sign in as that editor in a separate session and confirm the library appears, but editor assignment and rights-clearance controls do not.
5. Create a draft MB collection and a separate draft PBL collection. Confirm the PBL type is separate from Past Questions assessment types.
6. Add an original source item and map it to a curriculum topic. Confirm it remains a draft.
7. As an admin, enter the sharing permission basis and clear rights. Publish the collection, then publish its source item.
8. Sign in as an ordinary learner and verify that only published, rights-cleared content is visible through the authenticated library policies. Verify drafts remain inaccessible.
9. Revoke the editor assignment and confirm the account no longer shows the authoring workspace after reloading.

## Boundaries

This run does not build the learner-facing catalogue, structured answer/rubric editor, PBL staged reveal workflow, derivative MCQ/True-False review interface, bulk import, or file storage. It does not enable student submissions. It does not change existing profile/class mappings, question-bank files, answer history, scoring, streaks, analytics, or leaderboards.

The SQL migration and frontend changes are repository artifacts until deployed/applied. A successful repository commit is not a substitute for the manual smoke test above.
