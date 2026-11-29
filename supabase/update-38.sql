-- DxDrill update 38: one-step, permission-safe library publication.
-- Atomic publication includes learner-safe source content. Facilitator content stays private.
-- Only independently approved practice derivatives are exposed by the catalogue.
-- Additive and safe to re-run.
create or replace function public.library_publish_collection(p_collection_id uuid)
returns jsonb language plpgsql security definer set search_path = public, auth as $$
declare v_collection public.library_collections%rowtype; v_items integer; v_answers integer; v_rubrics integer; v_parts integer;
begin
  if auth.uid() is null or not public.is_library_editor() then
    raise exception 'You do not have permission to publish library content.' using errcode = '42501';
  end if;
  select * into v_collection from public.library_collections where id=p_collection_id for update;
  if not found then raise exception 'Collection not found.'; end if;
  if v_collection.rights_status <> 'cleared' or v_collection.audience_scope <> 'all_authenticated'
     or nullif(trim(coalesce(v_collection.rights_basis,'')), '') is null then
    raise exception 'Sharing rights must be cleared by a platform admin before publication.';
  end if;
  if v_collection.status='archived' then raise exception 'Archived collections cannot be published.'; end if;
  select count(*) into v_items from public.library_items
    where collection_id=p_collection_id and status not in ('archived','rejected');
  if v_items=0 then raise exception 'Add at least one source item before publishing.'; end if;
  update public.library_items set status='published'
    where collection_id=p_collection_id and status in ('draft','pending_review');
  update public.library_answers a set status='published' from public.library_items i
    where a.item_id=i.id and i.collection_id=p_collection_id
      and a.answer_kind <> 'facilitator_notes' and a.status in ('draft','pending_review');
  update public.library_rubric_criteria r set status='published' from public.library_items i
    where r.item_id=i.id and i.collection_id=p_collection_id and r.status in ('draft','pending_review');
  update public.library_item_parts p set status='published' from public.library_items i
    where p.item_id=i.id and i.collection_id=p_collection_id
      and p.part_type <> 'instruction' and p.status in ('draft','pending_review');
  update public.library_collections set status='published', audience_scope='all_authenticated' where id=p_collection_id;
  select count(*) into v_answers from public.library_answers a join public.library_items i on i.id=a.item_id
    where i.collection_id=p_collection_id and a.status='published';
  select count(*) into v_rubrics from public.library_rubric_criteria r join public.library_items i on i.id=r.item_id
    where i.collection_id=p_collection_id and r.status='published';
  select count(*) into v_parts from public.library_item_parts p join public.library_items i on i.id=p.item_id
    where i.collection_id=p_collection_id and p.status='published';
  return jsonb_build_object('collection_id',p_collection_id,'source_items_published',v_items,
    'answers_published',v_answers,'rubric_criteria_published',v_rubrics,'case_parts_published',v_parts);
end $$;
revoke all on function public.library_publish_collection(uuid) from public, anon;
grant execute on function public.library_publish_collection(uuid) to authenticated;
