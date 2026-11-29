# Shared MDCN Curriculum and Institution-Aware DxDrill

## Architectural decision

DxDrill has one shared medical-learning core and multiple institution contexts. The existing curriculum and question bank are shared platform content; they are not owned by FUHSO and must not be duplicated per school.

The platform should distinguish three scopes:

1. **Shared learning core** — the common MDCN-aligned curriculum structure, subject/topic identifiers, learning objectives, and platform question bank. All eligible medical students can use this content regardless of institution.
2. **Institution-owned learning resources** — past examination papers, incourses, PBL cases, departmental handouts, local assessments, and institution-specific marking guides. These belong to an institution and are visible according to that institution's membership and publication rules.
3. **Learner identity and context** — a student's institution membership, programme, admission cohort/class, and institution role. This controls institution-specific resources and administration; it does not redefine the shared curriculum.

## Non-negotiable invariants

- Never copy the shared question bank or shared topic tree once per institution.
- Never add an institution ownership requirement to existing shared question, topic, practice, exam, or progress records.
- A student's institution membership must not silently change their shared curriculum access.
- Existing FUHSO accounts, profiles.class_id values, answers, scores, streaks, analytics, and leaderboards must continue to work unchanged during rollout.
- Institution classes/cohorts are institution-scoped. They are not replacements for, or aliases of, shared curriculum topics.
- Institution-owned resources must be isolated by institution on the server, not merely hidden in the UI.
- A resource may be explicitly platform-wide/shared in a future content model, but it must never become public simply because it has no institution assigned.
- Institution-specific curriculum variations, if ever required, should be represented as mappings or overlays onto shared topic IDs—not copied question banks or forked topic trees.

## Current implementation baseline

supabase/update-32.sql introduced institutions, institution_memberships, institution_classes, and institution_invites. It deliberately did not modify existing profiles, class assignments, shared learning content, or progress records.

supabase/update-33.sql introduced a platform-admin feature flag and institution creation/renaming controls. The institution UI remains disabled by default.

The current frontend still uses the legacy profiles.class_id and shared DX.curriculum.classes flow. The new institution_classes table is not yet integrated into learner profile selection or class administration. Do not assume institution cohorts are already active or connected.

## Target data relationships

- Platform → shared curriculum → shared subjects/topics/objectives → shared question bank.
- Platform → institutions → institution memberships.
- Institution → institution classes/cohorts → member learner context.
- Institution → institution-owned resources → optional references to shared subject/topic IDs.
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

### C. Build the institution resource library

- Add metadata for past papers, incourses, PBL cases, model answers, rubrics, and departmental resources.
- Scope institution-owned records and file access by institution membership and role.
- Support draft, review, published, and archived states.
- Record source/provenance and rights/permission status before publication.
- Link resources to shared subject/topic IDs where applicable.
- Keep official answers distinct from suggested or community-contributed answers.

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
3. A learner in Institution A cannot read Institution B's private resources, members, or reports.
4. Institution admins cannot grant themselves platform-admin privileges or administer another institution.
5. Institution-specific class IDs cannot be used across institutions.
6. Disabling the institution UI does not delete memberships, classes, invitations, or resources.
7. No institution migration or backfill runs until a reviewed mapping exists.

## Scope boundary

This document records the architecture and rollout contract. It does not itself enable institution features, migrate users, alter the shared question bank, or create resource tables. Those changes should be delivered as separately reviewed additive migrations and application changes.
