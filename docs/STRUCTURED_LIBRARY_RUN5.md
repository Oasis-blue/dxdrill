# Structured learning library — Run 5

Run 5 extends the existing admin/content-editor workspace using the tables already created by `supabase/update-35.sql`. **No new database migration is required.**

## Structured PBL authoring

- Add ordered child sections to a source case using `library_item_parts`.
- Support PBL stages/reveals, learning objectives, context, discussion prompts, facilitator instructions and other typed sections.
- Preserve optional reveal order separately from display sort order.
- Keep each section as a draft until an editor publishes it.
- A section can be published only after its source item is published. Learner visibility still inherits the published, rights-cleared parent collection and source item RLS rules.

## MCQ and True/False derivatives

- Create a derivative linked to its original source item using `library_derivatives`.
- MCQs require a question, exactly four non-empty options, an answer index from 0–3, and an explanation.
- True/False stems require a stem and at least one statement; every statement requires text, a boolean answer and an explanation.
- Save new derivatives as drafts, then submit them for review.
- An editor cannot approve their own derivative; another editor must review it. Platform admins retain the database-authorised override.
- Approval records the reviewer and timestamp. Editing approved content resets it to pending review under the existing database trigger.
- Approval does **not** import or link the derivative to the live question bank. Live-bank linking remains a separate admin-only operation.

## Security and compatibility

- The existing RLS policies and database trigger enforce editor-only authoring, learner visibility, independent review and admin-only live-bank linking.
- No student submission flow, storage bucket, bulk import or automatic bank promotion is introduced.
- Existing question IDs, answer history, TF attempts, scoring, streaks, analytics, profiles and legacy class mappings remain untouched.
- The new script loads after `js/library.js` and before `js/cloud.js`; the service worker shell includes it.
- App shell version is bumped to 14.97.

## Validation checklist

1. Sign in as an appointed content editor and open Account.
2. Add several PBL parts with distinct reveal orders and verify each is stored as a draft.
3. Publish the source collection and source item only after rights clearance; then publish the PBL parts.
4. Create an MCQ derivative with four options and a True/False derivative with multiple statements.
5. Verify malformed JSON, missing explanations, invalid answer indices and non-boolean T/F answers are rejected before saving.
6. Submit a derivative for review. Confirm the author cannot approve their own derivative as a non-admin editor.
7. Review it from a different editor account and approve or reject it.
8. Confirm approval leaves the derivative in the library only; no live MCQ/TF bank record is created.
9. Verify an ordinary learner cannot read draft parts or unapproved derivatives, and can read only published child content under a published, rights-cleared source item.

This run is committed to the existing architecture branch and PR. It is not merged or deployed, and the checklist has not been executed against a live browser/database session.
