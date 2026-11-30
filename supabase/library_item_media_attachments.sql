-- DxDrill: secure image attachments for structured library questions.
begin;
create table if not exists public.library_item_media (
 id uuid primary key default gen_random_uuid(), item_id uuid not null references public.library_items(id) on delete cascade,
 media_kind text not null default 'image' check(media_kind='image'), sort_order integer not null default 0,
 storage_path text not null unique, file_name text not null check(char_length(trim(file_name)) between 1 and 240),
 mime_type text not null check(mime_type in ('image/jpeg','image/png','image/webp','image/gif')),
 byte_size bigint not null check(byte_size>0 and byte_size<=5242880), alt_text text not null check(char_length(trim(alt_text)) between 3 and 500),
 caption text, status text not null default 'draft' check(status in ('draft','published','archived')),
 created_by uuid references auth.users(id) on delete set null, created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 unique(item_id,sort_order), check(storage_path=item_id::text||'/'||split_part(storage_path,'/',2) and split_part(storage_path,'/',2)<>'' and position('/' in substring(storage_path from length(item_id::text)+2))=0)
);
create index if not exists library_item_media_item_order on public.library_item_media(item_id,sort_order,status);
alter table public.library_item_media enable row level security;
revoke all on public.library_item_media from anon,authenticated; grant select,insert,update,delete on public.library_item_media to authenticated;
drop policy if exists library_item_media_read on public.library_item_media;
create policy library_item_media_read on public.library_item_media for select to authenticated using((status='published' and public.library_item_is_visible(item_id)) or public.is_library_editor());
drop policy if exists library_item_media_insert on public.library_item_media;
create policy library_item_media_insert on public.library_item_media for insert to authenticated with check(public.is_library_editor() and status='draft' and created_by=auth.uid() and exists(select 1 from public.library_items i where i.id=item_id));
drop policy if exists library_item_media_update on public.library_item_media;
create policy library_item_media_update on public.library_item_media for update to authenticated using(public.is_library_editor()) with check(public.is_library_editor() and (status<>'published' or public.library_item_is_visible(item_id)));
drop policy if exists library_item_media_delete on public.library_item_media;
create policy library_item_media_delete on public.library_item_media for delete to authenticated using(public.is_library_editor());
create or replace function public.library_guard_item_media() returns trigger language plpgsql set search_path=public,auth as $$ begin
 if tg_op='INSERT' then if not public.is_library_editor() then raise exception 'not allowed' using errcode='42501'; end if; new.created_by:=auth.uid();
 else new.created_by:=old.created_by; new.updated_at:=now();
 if new.item_id is distinct from old.item_id or new.storage_path is distinct from old.storage_path or new.file_name is distinct from old.file_name or new.mime_type is distinct from old.mime_type or new.byte_size is distinct from old.byte_size then raise exception 'media file identity is immutable; replace the attachment instead'; end if; end if;
 if new.status='published' and not public.library_item_is_visible(new.item_id) then raise exception 'media can only be published with a published, rights-cleared source question'; end if; return new; end $$;
drop trigger if exists library_item_media_guard on public.library_item_media;
create trigger library_item_media_guard before insert or update on public.library_item_media for each row execute function public.library_guard_item_media();
revoke all on function public.library_guard_item_media() from public,anon,authenticated;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('library-question-media','library-question-media',false,5242880,array['image/jpeg','image/png','image/webp','image/gif']::text[]) on conflict(id) do update set public=false,file_size_limit=5242880,allowed_mime_types=array['image/jpeg','image/png','image/webp','image/gif']::text[];
drop policy if exists library_question_media_read on storage.objects;
create policy library_question_media_read on storage.objects for select to authenticated using(bucket_id='library-question-media' and (public.is_library_editor() or exists(select 1 from public.library_item_media m where m.storage_path=name and m.status='published' and public.library_item_is_visible(m.item_id))));
drop policy if exists library_question_media_insert on storage.objects;
create policy library_question_media_insert on storage.objects for insert to authenticated with check(bucket_id='library-question-media' and public.is_library_editor() and exists(select 1 from public.library_items i where i.id::text=(storage.foldername(name))[1]));
drop policy if exists library_question_media_update on storage.objects;
create policy library_question_media_update on storage.objects for update to authenticated using(bucket_id='library-question-media' and public.is_library_editor()) with check(bucket_id='library-question-media' and public.is_library_editor());
drop policy if exists library_question_media_delete on storage.objects;
create policy library_question_media_delete on storage.objects for delete to authenticated using(bucket_id='library-question-media' and public.is_library_editor());
comment on table public.library_item_media is 'Image attachments for structured source questions, governed by source item publication and rights state.';
commit;
select to_regclass('public.library_item_media') as media_table,(select public from storage.buckets where id='library-question-media') as bucket_is_public,(select file_size_limit from storage.buckets where id='library-question-media') as max_file_bytes;
