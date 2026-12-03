-- Source transcription correction · FUHSO Cardiovascular CA · 8 November 2024
-- The supplied photograph prints "(b)" before BOTH Isotonic exercise and
-- Sudden sit to stand switch, followed by "(c)" Pregnancy. Preserve source text.
begin;

do $$
declare qid uuid; n integer;
begin
 select i.id into qid
 from public.library_items i
 join public.library_collections c on c.id=i.collection_id
 where c.source_reference='FUHSO-PHYS-INC-2024-11-08-CARDIO-200L'
   and i.sort_order=4 and c.status='draft';
 if qid is null then raise exception 'Draft Cardiovascular Question 4 not found; correction aborted.'; end if;

 update public.library_items
 set prompt='Write short notes on cardiovascular adjustments in the following conditions\n(b) Isotonic exercise\n(b) Sudden sit to stand switch\n(c) Pregnancy.'
 where id=qid;

 update public.library_item_parts
 set heading='(b)', body='(b) Isotonic exercise.'
 where item_id=qid and sort_order=1;
 get diagnostics n = row_count;
 if n<>1 then raise exception 'Expected to correct one Question 4 first subpart; updated %.',n; end if;

 update public.library_item_parts
 set heading='(b)', body='(b) Sudden sit to stand switch.'
 where item_id=qid and sort_order=2;
 get diagnostics n = row_count;
 if n<>1 then raise exception 'Expected to correct one Question 4 second subpart; updated %.',n; end if;

 update public.library_item_parts
 set heading='(c)', body='(c) Pregnancy.'
 where item_id=qid and sort_order=3;
 get diagnostics n = row_count;
 if n<>1 then raise exception 'Expected to correct one Question 4 third subpart; updated %.',n; end if;
end $$;

commit;

select i.sort_order,i.prompt,ip.sort_order as part_order,ip.heading,ip.body
from public.library_collections c
join public.library_items i on i.collection_id=c.id
left join public.library_item_parts ip on ip.item_id=i.id
where c.source_reference='FUHSO-PHYS-INC-2024-11-08-CARDIO-200L' and i.sort_order=4
order by ip.sort_order;
