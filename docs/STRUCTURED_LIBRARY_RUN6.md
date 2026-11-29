# Learner shared resource catalogue — Run 6

Run 6 adds the learner-facing `#library` route and a Resources navigation link. It reads from the structured library created in Run 3 and authored through Runs 4–5.

## Learner experience

- One shared catalogue for authenticated DxDrill learners across participating institutions.
- Past Questions are grouped by MB examination, incourse and other formal assessment; Class PBLs remain a separate type.
- Search across collection titles, question text, topic, cohort and source attribution.
- Filters for the Past Questions umbrella and its MB/incourse/other-assessment subtypes, separate Class PBLs, institution of origin, academic year, session/sitting and subject/topic.
- Collection cards retain institution/source attribution, cohort, year/session and sitting date where available.
- Original source question wording is preserved.
- Published PBL parts with reveal order are disclosed progressively, one stage at a time. Non-staged published context/objectives/instructions remain visible.
- Published proposed answers, official answer keys, facilitator notes and rubrics are shown separately and collapsed by default.
- Only approved MCQ and True/False derivatives appear as reviewed practice material; answer/explanation reveal is deliberate.

## Access and security

- The page requires sign-in because the existing library RLS grants no anonymous reads.
- The catalogue queries only published collections/items and published child content, plus approved derivatives.
- RLS remains the security boundary: collection rights must be cleared and audience must be `all_authenticated`; item and child visibility inherit from the source item.
- Draft, pending, rejected, archived, rights-uncleared and restricted resources are not exposed to learners.
- Institution of origin is attribution/filter metadata, not an access restriction.
- `supabase/update-37.sql` tightens learner RLS so published facilitator notes and facilitator-instruction parts remain editor-only. Apply it after update-36.sql before learner smoke testing. The UI also omits these content types as defence in depth.
- No direct write actions are exposed on the learner route.

## Compatibility and validation

- Added `js/library-catalogue.js` after cloud initialization and before the app router.
- Added the route and Resources navigation link.
- Added the script to the service-worker shell and bumped app/service-worker version to 14.98.
- The route does not modify the live question bank, question IDs, answer histories, scores, streaks, analytics, profiles or institution memberships.
- No Storage bucket, file uploads, student submissions, automatic derivative promotion or new access policy is included.
- Repository-level JavaScript syntax/structure and wiring checks are required before merge. Live authenticated learner/editor smoke tests remain outstanding. Run 6 is not ready for learner rollout until update-37.sql has been applied and cross-role visibility is tested.
