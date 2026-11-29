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
