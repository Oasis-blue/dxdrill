# Shared MDCN Curriculum and Institution-Aware DxDrill

## Architectural decision

DxDrill has one shared medical-learning core and multiple institution contexts. The existing curriculum and question bank are shared platform content; they are not owned by FUHSO and must not be duplicated per school.

The platform should distinguish three scopes:

1. **Shared learning core** — the common MDCN-aligned curriculum structure, subject/topic identifiers, learning objectives, and platform question bank. All eligible medical students can use this content regardless of institution.
2. **Institution-origin learning resources** — past examination papers, incourses, PBL cases, departmental handouts, local assessments, and institution-specific marking guides. These retain their institution of origin for attribution and filtering, but approved/published resources are discoverable and readable by every DxDrill learner account, regardless of the learner's institution. Origin is not an access boundary.
3. **Learner identity and context** — a student's institution membership, programme, admission cohort/class, and institution role. This controls institution-specific resources and administration; it does not redefine the shared curriculum.

## Non-negotiable invariants

- Never copy the shared question bank or shared topic tree once per institution.
- Never add an institution ownership requirement to existing shared question, topic, practice, exam, or progress records.
- A student's institution membership must not silently change their shared curriculum access.
- Existing FUHSO accounts, profiles.class_id values, answers, scores, streaks, analytics, and leaderboards must continue to work unchanged during rollout.
- Institution classes/cohorts are institution-scoped. They are not replacements for, or aliases of, shared curriculum topics.
- Resource origin and resource audience are separate fields/concepts. An institution-of-origin label must never silently restrict access to that institution's members.
- Published resources with cleared sharing rights are readable by all authenticated DxDrill learner accounts, regardless of institution. Anonymous internet access is not implied by this decision.
- Drafts, pending reviews, rejected submissions, and archived resources are excluded from the learner-facing catalogue. Moderation access is role-controlled.
- Restricted resources are exceptional and require an explicit access scope plus a recorded reason/rights basis; they are never restricted merely because an institution is named as origin.
- File storage permissions must enforce the same audience and publication rules as resource metadata. Hiding a link in the UI is not access control.
- Institution-specific curriculum variations, if ever required, should be represented as mappings or overlays onto shared topic IDs—not copied question banks or forked topic trees.

## Current implementation baseline

supabase/update-32.sql introduced institutions, institution_memberships, institution_classes, and institution_invites. It deliberately did not modify existing profiles, class assignments, shared learning content, or progress records.

supabase/update-33.sql introduced a platform-admin feature flag and institution creation/renaming controls. The institution UI remains disabled by default.

The current frontend still uses the legacy profiles.class_id and shared DX.curriculum.classes flow. The new institution_classes table is not yet integrated into learner profile selection or class administration. Do not assume institution cohorts are already active or connected.

## Target data relationships

- Platform → shared curriculum → shared subjects/topics/objectives → shared question bank.
- Platform → institutions → institution memberships.
- Institution → institution classes/cohorts → member learner context.
- Institution → resources originating from that institution → optional references to shared subject/topic IDs; origin does not imply exclusive visibility.
- Learner → shared progress and answers, plus institution membership/context.

A learner's progress against shared questions remains the learner's own platform progress. Institution membership may be used for institution-level reporting later, but must not create duplicate progress histories.

## Rollout sequence

### A. Preserve and clarify shared curriculum

- Keep existing topic IDs and question IDs stable.
- Treat the existing curriculum as the shared MDCN-aligned core.
- Do not migrate existing questions or profiles to institution-owned rows.
- Document any institution-specific teaching sequence as a mapping to shared topic IDs.

### B. Finish institution cohort integration

- Add an explicit, validated learner-to-institution-class association.
- Ensure a class belongs to the same institution as the learner's active membership.
- Keep legacy profiles.class_id readable and writable during a compatibility period.
- Define a safe FUHSO onboarding/backfill plan only after the actual existing class values and intended cohort mapping have been reviewed.
- Do not automatically assign every existing account to an institution based only on a legacy class label.

### C. Build the cross-institution learning resources library

- Make the learner-facing catalogue available to every authenticated DxDrill learner, not just members of the resource's originating institution.
- Store institution of origin as attribution/filter metadata, separately from audience/access scope.
- Support past papers, incourses, PBL cases, model answers, rubrics, lecture notes, handouts, and other approved study resources.
- Provide search and filters for institution of origin, academic year/session, resource type, subject, shared curriculum topic, and verification/publication status where appropriate.
- Support draft, pending review, published, rejected, and archived states; only eligible published records appear in learner search results.
- Record source/provenance, submitter, review history, and explicit sharing/permission basis before publication. Do not publish copyrighted or institution-confidential material without a suitable permission basis.
- Distinguish trust labels such as Official, DxDrill-reviewed, and Community-contributed from access scope. A trust label is not a substitute for rights review.
- Keep official answer keys distinct from suggested/community-contributed explanations, and label each clearly.
- Enforce metadata and file access together with server-side policies. Public-to-all DxDrill learners means all authenticated platform accounts, not anonymous public internet access. Exceptional restricted resources require an explicit scope and reason.

### D. Institution administration and reporting

- Add institution-admin workflows for members, cohorts, resources, and moderation.
- Keep platform-admin controls separate from institution-admin controls.
- Ensure institution analytics only aggregate learners belonging to that institution and do not leak another institution's records.

### E. Multi-school readiness

- Test cross-institution isolation with at least two test institutions.
- Test existing FUHSO account compatibility and shared question practice.
- Keep institution features disabled until database migrations, RLS, frontend flows, and tests are all ready.

## Required safety checks before enabling institutions

1. Existing FUHSO users can still sign in and use the full shared question bank.
2. Shared question IDs, topic IDs, answer history, scores, streaks, and analytics are unchanged.
3. A learner in Institution A can discover and read published, rights-cleared resources originating from Institution B; they cannot read Institution B's drafts, restricted resources, members, or reports.
4. Institution admins cannot grant themselves platform-admin privileges or administer another institution.
5. Institution-specific class IDs cannot be used across institutions.
6. Disabling the institution UI does not delete memberships, classes, invitations, or resources.
7. No institution migration or backfill runs until a reviewed mapping exists.

## Scope boundary

This document records the architecture and rollout contract. It does not itself enable institution features, migrate users, alter the shared question bank, or create resource tables. Those changes should be delivered as separately reviewed additive migrations and application changes.


## Resource-library visibility decision (29 November 2026)

The default learner experience is a shared, cross-institution catalogue. A student at any participating school can search for and read published, rights-cleared resources uploaded by another school. The institution of origin is shown prominently and can be used as a filter; it is provenance, not an entitlement check. This avoids siloing useful past questions and PBL learning materials by school.

The initial audience decision covers authenticated DxDrill learner accounts across all institutions. It does not automatically expose files to anonymous visitors or the general internet. Resource-level exceptions may be restricted only through an explicit access scope supported by a documented reason or rights requirement. All publication and file-download paths must enforce the same policy server-side.

Recommended learner filters: institution of origin, academic year/session, resource type, subject, and topic. Recommended resource types include past questions/papers, incourses, PBL cases, answer keys/model answers, lecture notes, handouts, and other study resources. Verification labels (Official, DxDrill-reviewed, Community-contributed) describe provenance/review confidence, not who may access a resource.

## Repository audit baseline

At the time of this decision, the checked `supabase/setup.sql` and institution migrations (`update-32.sql`, `update-33.sql`) contain no resource-library tables or Supabase Storage bucket/object policies for this feature. The current navigation also has no learner-facing Resources/Library route. Therefore implementation needs a new additive data/storage design and a new UI entry point; it must not repurpose the shared question bank or alter existing progress tables.

## Structured learning library content model (29 November 2026)

### Catalogue taxonomy

"Past Questions" is the umbrella collection for formal examination questions and papers. It is not a peer category beside incourses or MB examinations.

- **Past Questions → MB examinations** — record the examination set/cohort and year/session. FUHSO's initial MB collection is U20, the Pioneer Set; do not create MB collections for other sets until those examinations exist and source material is supplied.
- **Past Questions → Incourses** — record the set/cohort, year/session, subject/course, and assessment sitting where known.
- **Past Questions → Other formal assessments** — retain the actual assessment type as metadata rather than creating overlapping top-level categories.
- **Class PBLs** — a distinct learning-content type, with case stages, learning objectives, prompts, suggested responses, and facilitator/marking rubrics where supplied.

Question format is an item-level property, not a collection-level assumption. A paper or assessment may contain essay, short-answer, MCQ, or other question formats. Keep original source wording and structure intact.

### Source content and practice derivatives

- Store authored content as structured text and fields; the initial library is not a PDF/document-upload repository.
- Preserve the source item as the canonical record. Keep proposed/model answers, official answer keys, marking schemes, and rubrics as distinct records or clearly typed sections with provenance and review status.
- Generated MCQ, True/False, and other practice items are derivatives linked to their source item. They must never silently replace or rewrite the original source.
- Generated derivatives must enter a review queue and must not be added to the shared live question bank until an authorised reviewer approves them. Preserve source linkage and generation/review provenance when approved.
- Map resources and derivatives to existing shared subject/topic IDs where appropriate. Do not invent duplicate institution-specific topic trees.

### Initial authoring and moderation permissions

- Initially, only platform admins and explicitly authorised content editors may create, edit, submit for review, publish, reject, archive, or manage library content.
- Student submissions are not enabled in the initial release.
- Design the content and moderation model so a later student-facing contribution/checker page can be added. Future student contributions must enter a pending-review state and must not become visible in the learner catalogue or live question bank until approved.
- Keep content-editor permissions separate from institution membership and ordinary learner permissions. Being a student or institution member does not automatically grant content-editing rights.

### FUHSO initial scope and factual guardrails

- The first FUHSO MB collection is **U20 — Pioneer Set**. It is the only set identified as having written MB examinations so far.
- Other sets' available material should be classified as incourses and/or class PBLs according to what was actually done; do not label those as MB examinations.
- Keep academic year/session, cohort/set, subject, assessment type, and source provenance as separate metadata fields so the catalogue remains accurate as more material is added.

## Run 2 — existing-system compatibility audit and proposed content model (29 November 2026)

### Confirmed existing implementation

- The learner question bank is currently delivered as static JSON files listed in `data/manifest.json`. The loader in `js/data.js` resolves every question to the existing shared curriculum subject/area/topic IDs and attaches its source filename.
- MCQs are stored as question records with stable string IDs, prompt, options, answer index, explanation, and optional fields such as open-ended prompt/accepted answers, image, verification and references.
- True/False stems are a distinct `type: "tf"` record with a stem prompt and an array of statements, each carrying a boolean answer and explanation. The loader validates these records and stores them separately in `DX.tfStems`.
- Learner answers, True/False attempts, question reports, profiles and leaderboard-valid question IDs are separate Supabase records. Existing answer history and score calculations rely on stable question IDs.
- Admin authorization currently centres on `profiles.is_admin` and `public.is_admin()`. Institution membership/admin roles are a separate, currently feature-gated system. No content-editor role or content-library authoring permission system was found.
- The existing Question Quality Check in `js/features.js` is a local browser-side heuristic review aid for loaded MCQs and T/F stems. It is not a content editor, moderation queue, approval workflow, or publication mechanism.
- Existing question reports are learner-submitted flags for existing bank question IDs. They are not a suitable storage model for new essay/PBL content submissions.
- No resource-library tables, library publication workflow, library route, or resource storage bucket/policies were found in the audited setup and migrations. The initial library can therefore be text-first without introducing file storage.
- Existing FUHSO classes such as U20 are represented in the legacy `classes`/profile class flow. The institution-class tables introduced separately are not yet integrated with that learner flow. Do not silently equate these identifiers or migrate learner class memberships as part of the library.

### Proposed data model (design recommendation; not yet implemented)

Use a relational source library, separate from the live question bank:

1. **`library_collections`** — a source paper/set or PBL collection. Store institution of origin (nullable reference), collection kind (MB, incourse, other formal assessment, PBL), display title, cohort/set label, academic year/session, sitting/date where known, source/rights status, provenance, publication status and timestamps. "Past Questions" is the learner-facing umbrella for formal assessment collections; MB/incourse/other assessment are collection filters, not competing top-level categories. PBL remains a separate learner-facing content type.
2. **`library_items`** — individual source questions or case records in a collection, with stable ID, order, subject/topic mapping, item format (essay, short answer, MCQ, etc.), original wording, publication/review state and source attribution. A paper may contain mixed item formats.
3. **`library_item_parts`** — ordered structured text blocks for multi-part content such as PBL case reveals, prompts, learning objectives and other staged content. This avoids flattening a PBL into one long text field and supports future progressive disclosure.
4. **`library_answers`** — separate answer records with an explicit kind such as proposed/model answer or official answer key, plus author/source, review status and provenance. Never imply that a proposed answer is an official institutional answer.
5. **`library_rubric_criteria`** — ordered criteria, descriptors and marks/weights associated with an item or answer, where a marking scheme is available.
6. **`library_derivatives`** — generated or manually adapted practice records linked to their source item, with format (MCQ/T-F/etc.), content payload, generation provenance, reviewer, review status and optional approved live-bank question ID. A derivative is not live merely because it was generated or saved.

The exact column constraints and RPC signatures should be finalised in the migration design review before SQL is written. Prefer stable UUID primary keys for library records and preserve the existing string IDs for live question-bank records.

### Roles, visibility and workflow

- Add a dedicated content-editor assignment/role, managed only by platform admins. Do not grant editing rights merely because someone belongs to an institution or is an institution admin.
- Initial write actions are limited to platform admins and assigned content editors. Learners have read access only to published, rights-cleared records.
- Keep workflow states explicit (at minimum draft, pending review, published, rejected and archived). A resource must not enter student search or catalogue until it is both published and rights-cleared.
- Enforce visibility in database RLS and any future RPCs, not only by hiding buttons in JavaScript. Avoid direct client writes to privileged publication fields; use narrowly scoped, authorization-checked functions.
- Do not create a Storage bucket for the initial text-first release. If attachments are introduced later, object access policies must mirror the metadata publication/audience rules.
- Student contributions remain disabled in the initial release. A future checker/submission page can create pending submissions, but must not confer editor permissions or publish content directly.

### Integration boundaries and safeguards

- Keep source records and generated derivatives separate from `data/questions/*.json` and from learner answer/progress tables.
- An approved derivative may be promoted into the existing practice bank only through an explicit reviewed integration step. Preserve the source-library ID and derivative provenance in the resulting bank record or an auditable mapping. Do not automatically rewrite static question files or silently inject unreviewed content into `DX.questions`/`DX.tfStems`.
- Do not reuse an existing question ID for a derivative. Ensure IDs remain unique across MCQ and T/F modes and remain compatible with `valid_questions`, answer history, reports and leaderboard calculations.
- Existing question-report workflow remains for reporting issues with live bank questions. Library review/moderation is a separate workflow.
- Search should support text plus filters for source institution, collection kind, cohort/set, academic year/session, subject, topic and item format. Learner results must exclude unpublished, rejected, archived and rights-restricted content.
- No changes to `profiles.class_id`, institution membership, existing answer rows, True/False attempt rows, streaks, analytics or leaderboard semantics are needed for this feature.

### Run 2 outcome

The existing code and schema support a safe additive design. The recommended direction is a structured, text-first source library with separate collections, source items, ordered case parts, typed answers, rubric criteria, and linked practice derivatives; a dedicated content-editor role; and server-enforced publication controls.

This is a design/audit outcome only. No SQL migration, application route, role assignment, content import, question-bank edit, storage bucket, or production setting has been changed by Run 2.


## Run 3 — structured library database foundation (29 November 2026)

Added `supabase/update-35.sql` as an additive migration on the architecture branch. It is prepared for review and manual execution; it has **not** been run against the Supabase production database.

### Schema added

- `library_content_editors` — platform-wide editor assignments. Only platform admins can assign or revoke an editor through `admin_set_library_content_editor`. Institution membership and institution-admin status do not grant library editing rights.
- `library_collections` — source collections with source institution, a safe display-label snapshot of the institution name, collection type, title, cohort/set, academic year/session, sitting date, source attribution, rights evidence, audience scope and publication state. The snapshot lets cross-institution learners see resource origin without opening the private institution directory.
- `library_items` — canonical source questions/cases with stable UUIDs, order, item format, original prompt and subject/topic ID references.
- `library_item_parts` — ordered structured blocks for PBL stages, prompts, learning objectives, context and instructions.
- `library_answers` — typed proposed/model answers, official answer keys and facilitator notes, with separate provenance.
- `library_rubric_criteria` — ordered marking criteria, descriptors and optional marks.
- `library_derivatives` — generated/adapted MCQ, True/False and other practice content linked to its source item, with review provenance and an optional approved live-bank mapping field.

Collection type values preserve the agreed taxonomy: `mb`, `incourse`, `other_assessment`, and `pbl`. The learner-facing Past Questions grouping is formed from the first three; PBL remains separate. No U20 sample content or other cohort records are inserted.

### Security and publication controls

- All library tables have RLS enabled. Anonymous users receive no library access. Authenticated learners can read only published collection/item content whose rights are explicitly cleared for the shared authenticated DxDrill audience.
- Child parts, answers and rubrics inherit visibility from their parent item and collection. Approved derivatives remain separate from the live question bank.
- Only platform admins can change rights status. Clearance requires a recorded rights basis. Revoking clearance automatically unpublishes the collection, preventing continued catalogue visibility.
- Content editors can author and manage library records but cannot assign editor roles or clear rights. Collection and item publication is blocked unless the collection is rights-cleared and published for all authenticated learners.
- Derivative approval records the reviewer. A non-admin author cannot approve their own derivative; edits to approved derivative content reset it to pending review. A derivative already linked to the live bank cannot be edited by a content editor. Linking an approved derivative to a live question-bank ID is reserved to platform admins and does not itself perform an import.
- No Storage bucket, attachment policy, student submission flow, frontend route, pre-populated editor assignments, content import, or automatic live-bank promotion is included in this migration. The admin-only assignment function is present, but no user has been granted the editor role by this migration.

### Compatibility boundary

The migration does not modify `profiles`, `profiles.class_id`, existing institution memberships/classes, static question JSON, existing MCQ/True-False IDs, answer history, TF attempts, scoring, streaks, analytics or leaderboards. Subject/topic mappings are stored as references to the existing shared curriculum IDs; no duplicate curriculum tree is introduced.

### Run 3 status

The migration file and this architecture note are committed to the existing feature branch. This is a repository change only. It still requires SQL review and execution in the intended Supabase environment, followed by database-level tests of editor assignment, rights clearance/revocation, learner visibility, unpublished-child isolation and derivative review before any learner-facing UI is enabled.


## Run 5 — structured PBL authoring and derivative review (29 November 2026)

The existing authoring workspace now supports ordered PBL/case sections through `library_item_parts`, including staged reveals, learning objectives, context, discussion prompts and facilitator instructions. Each section is authored and published separately, and learner visibility inherits the published source item and rights-cleared collection rules.

The workspace also supports MCQ and True/False practice derivatives linked to their canonical source item. MCQs are validated for a question, four options, a valid answer index and explanation. True/False derivatives require a stem and at least one fully explained boolean statement. Derivatives are saved as drafts, submitted for review, and approved/rejected through the existing database review trigger. Non-admin authors cannot approve their own work. Approval does not import content into the live question bank; live-bank linking remains a separate admin-only action.

Run 5 uses the existing schema from `update-35.sql`; no new migration or changes to learner progress/question-bank tables are required. The module is included in the app shell and service-worker cache, with app version 14.97. Repository checks confirmed balanced JavaScript delimiters and matching app/service-worker versions. No browser/database smoke test has yet been run, and the PR remains unmerged/undeployed.


## Run 6 — learner-facing shared resource catalogue (29 November 2026)

Added a learner-facing Resources route backed by the structured library. Authenticated learners can search published collections and source questions across institutions, and filter by resource type (MB, incourse, other formal assessment, Class PBL), institution of origin, academic year and subject/topic. Source institution remains attribution/filter metadata rather than an access boundary. The route preserves original prompts, presents published answers and rubrics separately, and progressively reveals staged PBL parts. Only approved MCQ/True-False derivatives are shown as reviewed practice content, with answers/explanations deliberately revealed.

The page requires sign-in and relies on the existing RLS policies; it queries only published collection/items and published child content, plus approved derivatives. Draft, pending, rejected, archived, rights-uncleared and restricted resources remain inaccessible to ordinary learners. The route is added to app navigation and service-worker shell; app version is 14.98. Added `supabase/update-37.sql` to tighten learner RLS: published facilitator notes and facilitator-instruction parts remain editor-only even if mistakenly published. The catalogue also omits those content types. Apply update-37.sql after update-36.sql before learner smoke testing. Live learner/editor browser smoke tests remain outstanding.
