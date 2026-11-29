-- DxDrill update 37: keep facilitator-only library content out of learner reads.
-- Run after update-36.sql. Safe to re-run.
-- Editors retain access for authoring; ordinary learners cannot read facilitator notes/instructions.

begin;

drop policy if exists library_item_parts_read on public.library_item_parts;
create policy library_item_parts_read on public.library_item_parts
  for select to authenticated
  using (
    (status = 'published'
      and part_type <> 'instruction'
      and public.library_item_is_visible(item_id))
    or public.is_library_editor()
  );

drop policy if exists library_answers_read on public.library_answers;
create policy library_answers_read on public.library_answers
  for select to authenticated
  using (
    (status = 'published'
      and answer_kind <> 'facilitator_notes'
      and public.library_item_is_visible(item_id))
    or public.is_library_editor()
  );

comment on policy library_item_parts_read on public.library_item_parts is
  'Learners may read published non-facilitator parts of visible items; editors retain full access.';
comment on policy library_answers_read on public.library_answers is
  'Learners may read published proposed/model answers and official keys for visible items, but not facilitator notes; editors retain full access.';

commit;
