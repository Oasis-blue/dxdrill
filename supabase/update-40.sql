-- DxDrill update 40: Learning Library revision review, audit history and visibility.
-- Apply after update-39.sql. Additive; preserves all existing content and live bank records.

create table if not exists public.library_audit_log (
 id uuid primary key default gen_random_uuid(),
 entity_type text not null check(entity_type in ('collection','item','part','answer','rubric')),
 entity_id uuid not null, action text not null,
 actor_id uuid references auth.users(id) on delete set null,
 before_data jsonb, after_data jsonb, note text,
 created_at timestamptz not null default now()
);
create index if not exists library_audit_entity_time on public.library_audit_log(entity_type,entity_id,created_at desc);
alter table public.library_audit_log enable row level security;
revoke all on public.library_audit_log from public,anon,authenticated;
grant select on public.library_audit_log to authenticated;
drop policy if exists library_audit_read on public.library_audit_log;
create policy library_audit_read on public.library_audit_log for select to authenticated using(public.is_library_editor());

create table if not exists public.library_revisions (
 id uuid primary key default gen_random_uuid(),
 entity_type text not null check(entity_type in ('collection','item','part','answer','rubric')),
 entity_id uuid not null, payload jsonb not null check(jsonb_typeof(payload)='object' and payload<>'{}'::jsonb),
 base_updated_at timestamptz not null,
 status text not null default 'pending_review' check(status in ('pending_review','approved','rejected','withdrawn')),
 created_by uuid references auth.users(id) on delete set null,
 reviewed_by uuid references auth.users(id) on delete set null,
 created_at timestamptz not null default now(), reviewed_at timestamptz, review_note text
);
create index if not exists library_revisions_queue on public.library_revisions(status,created_at desc);
create index if not exists library_revisions_entity on public.library_revisions(entity_type,entity_id,created_at desc);
alter table public.library_revisions enable row level security;
revoke all on public.library_revisions from public,anon,authenticated;
grant select on public.library_revisions to authenticated;
drop policy if exists library_revisions_read on public.library_revisions;
create policy library_revisions_read on public.library_revisions for select to authenticated using(public.is_library_editor());

create or replace function public.library_stage_revision(p_entity_type text,p_entity_id uuid,p_payload jsonb)
returns jsonb language plpgsql security definer set search_path=public,auth as $$
declare t text; allowed text[]; current_row jsonb; old_row jsonb; stamp timestamptz; st text;
 rev_id uuid; k text; set_sql text;
begin
 if auth.uid() is null or not public.is_library_editor() then raise exception 'Not authorised' using errcode='42501'; end if;
 if p_payload is null or jsonb_typeof(p_payload)<>'object' or p_payload='{}'::jsonb then raise exception 'No editable fields supplied'; end if;
 case p_entity_type
 when 'collection' then t:='library_collections'; allowed:=array['title','cohort_label','academic_year','session_label','sitting_date','subject_id','source_attribution','provenance_notes'];
 when 'item' then t:='library_items'; allowed:=array['sort_order','item_format','prompt','subject_id','topic_id','source_item_label'];
 when 'part' then t:='library_item_parts'; allowed:=array['sort_order','part_type','heading','body','reveal_order'];
 when 'answer' then t:='library_answers'; allowed:=array['answer_kind','body','source_attribution','author_label'];
 when 'rubric' then t:='library_rubric_criteria'; allowed:=array['sort_order','criterion','descriptor','marks'];
 else raise exception 'Unsupported content type'; end case;
 for k in select jsonb_object_keys(p_payload) loop
  if not k=any(allowed) then raise exception 'Field % is not editable',k; end if;
 end loop;
 execute format('select to_jsonb(x),x.updated_at,x.status from public.%I x where x.id=$1 for update',t) into current_row,stamp,st using p_entity_id;
 if current_row is null then raise exception 'Content not found'; end if;
 if st in ('archived','rejected') then raise exception 'Restore content before editing'; end if;
 if st='published' then
  insert into public.library_revisions(entity_type,entity_id,payload,base_updated_at,created_by) values(p_entity_type,p_entity_id,p_payload,stamp,auth.uid()) returning id into rev_id;
  insert into public.library_audit_log(entity_type,entity_id,action,actor_id,before_data,after_data) values(p_entity_type,p_entity_id,'revision_submitted',auth.uid(),current_row,p_payload);
  return jsonb_build_object('mode','revision','revision_id',rev_id,'status','pending_review');
 end if;
 old_row:=current_row;
 select string_agg(format('%I=(jsonb_populate_record(null::public.%I,$2)).%I',key,t,key),', ') into set_sql from jsonb_object_keys(p_payload) key;
 execute format('update public.%I set %s where id=$1',t,set_sql) using p_entity_id,p_payload;
 execute format('select to_jsonb(x) from public.%I x where x.id=$1',t) into current_row using p_entity_id;
 insert into public.library_audit_log(entity_type,entity_id,action,actor_id,before_data,after_data) values(p_entity_type,p_entity_id,'draft_edited',auth.uid(),old_row,current_row);
 return jsonb_build_object('mode','saved','status','draft');
end $$;

create or replace function public.library_review_revision(p_revision_id uuid,p_decision text,p_note text default null)
returns jsonb language plpgsql security definer set search_path=public,auth as $$
declare r public.library_revisions%rowtype; t text; before_row jsonb; after_row jsonb; stamp timestamptz; st text; set_sql text;
begin
 if auth.uid() is null or not public.is_library_editor() then raise exception 'Not authorised' using errcode='42501'; end if;
 if p_decision not in ('approve','reject') then raise exception 'Decision must be approve or reject'; end if;
 select * into r from public.library_revisions where id=p_revision_id for update;
 if not found or r.status<>'pending_review' then raise exception 'Revision is no longer pending'; end if;
 if r.created_by=auth.uid() and not public.is_admin() then raise exception 'A different editor must review this revision' using errcode='42501'; end if;
 t:=case r.entity_type when 'collection' then 'library_collections' when 'item' then 'library_items' when 'part' then 'library_item_parts' when 'answer' then 'library_answers' when 'rubric' then 'library_rubric_criteria' end;
 execute format('select to_jsonb(x),x.updated_at,x.status from public.%I x where x.id=$1 for update',t) into before_row,stamp,st using r.entity_id;
 if before_row is null then raise exception 'Original content no longer exists'; end if;
 if stamp is distinct from r.base_updated_at or st<>'published' then raise exception 'Published content changed; submit a fresh revision'; end if;
 after_row:=before_row;
 if p_decision='approve' then
  select string_agg(format('%I=(jsonb_populate_record(null::public.%I,$2)).%I',key,t,key),', ') into set_sql from jsonb_object_keys(r.payload) key;
  execute format('update public.%I set %s where id=$1',t,set_sql) using r.entity_id,r.payload;
  execute format('select to_jsonb(x) from public.%I x where x.id=$1',t) into after_row using r.entity_id;
 end if;
 update public.library_revisions set status=case when p_decision='approve' then 'approved' else 'rejected' end, reviewed_by=auth.uid(),reviewed_at=now(),review_note=nullif(trim(coalesce(p_note,'')),'') where id=p_revision_id;
 insert into public.library_audit_log(entity_type,entity_id,action,actor_id,before_data,after_data,note) values(r.entity_type,r.entity_id,'revision_'||p_decision,auth.uid(),before_row,after_row,p_note);
 return jsonb_build_object('revision_id',p_revision_id,'status',case when p_decision='approve' then 'approved' else 'rejected' end);
end $$;

create or replace function public.library_set_content_state(p_entity_type text,p_entity_id uuid,p_action text)
returns jsonb language plpgsql security definer set search_path=public,auth as $$
declare t text; before_row jsonb; after_row jsonb; old_status text; new_status text;
begin
 if auth.uid() is null or not public.is_library_editor() then raise exception 'Not authorised' using errcode='42501'; end if;
 if p_action not in ('unpublish','archive','restore') then raise exception 'Unsupported action'; end if;
 t:=case p_entity_type when 'collection' then 'library_collections' when 'item' then 'library_items' when 'part' then 'library_item_parts' when 'answer' then 'library_answers' when 'rubric' then 'library_rubric_criteria' end;
 if t is null then raise exception 'Unsupported content type'; end if;
 execute format('select to_jsonb(x),x.status from public.%I x where x.id=$1 for update',t) into before_row,old_status using p_entity_id;
 if before_row is null then raise exception 'Content not found'; end if;
 if p_action='archive' then new_status:='archived';
 elsif p_action='restore' then if old_status<>'archived' then raise exception 'Only archived content can be restored'; end if; new_status:='draft';
 else if old_status<>'published' then raise exception 'Only published content can be unpublished'; end if; new_status:='draft'; end if;
 execute format('update public.%I set status=$2 where id=$1',t) using p_entity_id,new_status;
 execute format('select to_jsonb(x) from public.%I x where x.id=$1',t) into after_row using p_entity_id;
 insert into public.library_audit_log(entity_type,entity_id,action,actor_id,before_data,after_data) values(p_entity_type,p_entity_id,p_action,auth.uid(),before_row,after_row);
 return jsonb_build_object('entity_type',p_entity_type,'entity_id',p_entity_id,'status',new_status);
end $$;

revoke all on function public.library_stage_revision(text,uuid,jsonb) from public,anon;
revoke all on function public.library_review_revision(uuid,text,text) from public,anon;
revoke all on function public.library_set_content_state(text,uuid,text) from public,anon;
grant execute on function public.library_stage_revision(text,uuid,jsonb) to authenticated;
grant execute on function public.library_review_revision(uuid,text,text) to authenticated;
grant execute on function public.library_set_content_state(text,uuid,text) to authenticated;

drop policy if exists library_collections_update on public.library_collections;
create policy library_collections_update on public.library_collections for update to authenticated using(public.is_library_editor() and status<>'published') with check(public.is_library_editor() and status<>'published');
drop policy if exists library_items_update on public.library_items;
create policy library_items_update on public.library_items for update to authenticated using(public.is_library_editor() and status<>'published') with check(public.is_library_editor() and status<>'published');

drop policy if exists library_item_parts_write on public.library_item_parts;
drop policy if exists library_item_parts_insert on public.library_item_parts;
drop policy if exists library_item_parts_update on public.library_item_parts;
drop policy if exists library_item_parts_delete on public.library_item_parts;
create policy library_item_parts_insert on public.library_item_parts for insert to authenticated with check(public.is_library_editor() and status='draft');
create policy library_item_parts_update on public.library_item_parts for update to authenticated using(public.is_library_editor() and status<>'published') with check(public.is_library_editor() and status<>'published');
create policy library_item_parts_delete on public.library_item_parts for delete to authenticated using(public.is_library_editor() and status<>'published');

drop policy if exists library_answers_write on public.library_answers;
drop policy if exists library_answers_insert on public.library_answers;
drop policy if exists library_answers_update on public.library_answers;
drop policy if exists library_answers_delete on public.library_answers;
create policy library_answers_insert on public.library_answers for insert to authenticated with check(public.is_library_editor() and status='draft');
create policy library_answers_update on public.library_answers for update to authenticated using(public.is_library_editor() and status<>'published') with check(public.is_library_editor() and status<>'published');
create policy library_answers_delete on public.library_answers for delete to authenticated using(public.is_library_editor() and status<>'published');

drop policy if exists library_rubric_write on public.library_rubric_criteria;
drop policy if exists library_rubric_insert on public.library_rubric_criteria;
drop policy if exists library_rubric_update on public.library_rubric_criteria;
drop policy if exists library_rubric_delete on public.library_rubric_criteria;
create policy library_rubric_insert on public.library_rubric_criteria for insert to authenticated with check(public.is_library_editor() and status='draft');
create policy library_rubric_update on public.library_rubric_criteria for update to authenticated using(public.is_library_editor() and status<>'published') with check(public.is_library_editor() and status<>'published');
create policy library_rubric_delete on public.library_rubric_criteria for delete to authenticated using(public.is_library_editor() and status<>'published');
