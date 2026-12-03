# Competition and live-room integrity review — 3 December 2026

## Scope reviewed

Static review of:
- `supabase/setup.sql` and the competition/room functions.
- `js/comps.js` and `js/rooms.js`.
- Table privileges, row-level security policies and RPC grants.
- The admin competition-bank import and delete flows.
- README claims about score submission and competition marking.

This is a source review. It is not a live Supabase penetration test, load test or independent review of production database grants.

## Findings

### Timed competitions

**Server-side marking is already implemented.**

- The question bank (`competition_questions`) has RLS enabled and no direct table privileges for `anon` or `authenticated`.
- Students can read competition metadata, but the entries table exposes only limited columns to authenticated users; the score, assigned question IDs and answer rows are not directly readable.
- The browser submits a selected option to `comp_answer`; the database fetches the correct answer from the protected bank and calculates correctness and elapsed time.
- The entry row is locked while an answer is processed. The submitted question index must match the current index, and the database enforces the deadline.
- The student-facing state RPC returns the question and options, not the answer key. Review and student leaderboards are gated until the competition closes; admins have early operational visibility.

### Quizmaster-led and peer Live Rooms

**Answer marking is also server-side.**

- Room question and answer tables are not exposed for direct student reads.
- `room_answer` checks authentication, room membership, active question index, question timing and the server-stored answer.
- The first answer per player/question is the one that counts.
- The correct answer and explanation are returned only during the reveal/finished state.
- Team describe rounds use server-side role checks and score recording.

Peer challenges are different from the curated timed competition bank: the student creating a peer room supplies its questions and answer keys. After creation, the answer key is stored server-side and marking is server-side, but the creator controls the content and can choose an unfair or incorrect key. That is a content-governance limitation, not a client-side score-submission flaw.

### Practice points and ordinary practice leaderboards

These remain a separate, weaker trust model. MCQ/True-False progress and points are derived from client-submitted result records. Idempotent syncing prevents duplicate retries from inflating the same attempt, but it does not prove that the browser actually displayed and marked each question honestly. These points should not be used for high-stakes awards or prizes.

## Changes delivered in update 52

1. **Protect used question IDs.** An admin import may not change the pool, question, options, answer or explanation of a question ID already assigned to a competition attempt. Reuse an unchanged record or create a new ID for revised content.
2. **Freeze pools during scheduled/open competitions.** Imports into a pool are blocked while a competition using that pool (or the global bank) can still draw questions.
3. **Protect historical results.** A pool cannot be deleted while scheduled/open competitions depend on it or while historical entries still reference its question IDs.
4. **Serialise bank changes and starts.** A transaction-scoped advisory lock coordinates competition starts with imports and pool deletion, closing the race where a bank update could occur between question selection and attempt creation.
5. **Validate answer indexes.** Timed competitions accept only `-1` (timeout/skip) or option indexes 0–3; MCQ Live Room answers accept only 0–3.
6. **Harden function search paths.** Competition and room SECURITY DEFINER functions now put `pg_temp` explicitly last in their search path.

The migration is in `supabase/update-52.sql` and is appended to `supabase/setup.sql` for fresh installations.

## Remaining risks and sensible next improvements

- No system can guarantee that users do not collude, share accounts, use multiple accounts or communicate answers outside the app.
- Practice points remain client-submitted; keep them separate from competition awards.
- Peer-room creators control their own question content. Consider a report/flag flow and a curated question-bank option for larger public events.
- Add rate limits and monitoring for room-code joins and repeated answer RPC calls if the service grows.
- Add a database integration test against a disposable Supabase project for: non-member access, answer-key secrecy, early review denial, timeout handling, duplicate submissions, bank mutation during an active competition, historical question preservation and pool deletion.
- Run a real-device test of a complete competition and a Live Room, including simultaneous answers and reconnect/resume.

## Product-focus implications

Keep the curated, server-marked timed competition as the formal competitive product. Treat peer challenges and Hall mode as social learning activities. Treat practice points as motivational progress rather than a secure ranking. This avoids presenting three different trust models as if they offered the same competitive integrity.
