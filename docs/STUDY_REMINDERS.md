# DxDrill study reminders — implementation and setup

## Goal
Opt-in Web Push study reminders that can arrive while DxDrill is closed, subject to browser/OS support and notification permission. Reminders are disabled by default.

## Existing app behaviour
The streak uses the Lagos calendar day and requires five completed practice/Spotter questions. It remains available locally offline and syncs qualifying dates to the signed-in account when online. The account merges dates idempotently across devices; the local copy remains the offline cache. The first reminder release is a scheduled practice nudge, not a claim that a cloud streak is at risk.

## Repository implementation
- `supabase/update-24.sql`: account preferences, per-device Web Push subscriptions, RLS and daily-practice duplicate-delivery log.
- `supabase/update-29.sql`: includes the idempotent Daily Challenge reminder preference and per-user/per-competition delivery log additions at the end of the existing study-group migration.
- the appended email-reminder section at the end of `supabase/update-31.sql` (or the SQL block below): adds an independent email opt-in and private per-account/per-local-day email delivery log.
- `js/reminders.js`: Home-page discovery card and Account page controls; permission is requested only after the user presses Enable. Signed-in users can send a real test push from Account.
- `sw.js`: visible notification display and click-through into the app.
- `supabase/functions/study-reminders/index.ts`: authenticated subscription endpoint and test-push action, plus the secret-protected scheduled sender for daily-practice and opt-in Daily Challenge push reminders and Brevo email reminders. Email reminders are independent of push subscriptions and disabled by default. It uses `@mmmike/web-push` (Web Crypto, RFC 8291/8292) rather than Node-only crypto.
- `tools/vapid-keygen.html`: creates a VAPID key pair locally in the browser. It does not upload the keys.

## Supabase setup (dashboard only; no terminal)

1. Run `supabase/update-24.sql` in Supabase → SQL Editor.
2. In Supabase → Edge Functions, the function is currently displayed as **`study-reminders`**. It was originally deployed as **`swift-action`** and then renamed in the Dashboard; the invocation URL/slug shown by Supabase remains `/functions/v1/swift-action`. This is intentional: DxDrill must continue calling `https://dkullruinrnwjmhlxlpl.supabase.co/functions/v1/swift-action`. Do not change the URL to `/study-reminders` just because that is now the displayed function name. Paste/update the function code from `supabase/functions/study-reminders/index.ts` in the existing function.
3. In that function's settings, turn **Verify JWT** off. The function performs its own checks: student requests must contain a valid Supabase user token; scheduled requests must contain the private `REMINDER_CRON_SECRET`. Do not remove those checks.
4. Open the deployed DxDrill site at `/tools/vapid-keygen.html` and generate one VAPID key pair. In Supabase → Edge Functions → Secrets, add:
   - `VAPID_PUBLIC_KEY` — public key from the generator
   - `VAPID_PRIVATE_KEY` — private key from the generator (keep secret)
   - `VAPID_SUBJECT` — a contact URI such as `mailto:your-real-contact-email@example.com` (replace with a real address)
5. Run `supabase/update-25.sql` in SQL Editor. It enables the scheduler extensions, creates a random shared scheduler secret in Vault, and schedules the function once per minute.
6. Run `supabase/update-26.sql` in SQL Editor. It installs the atomic delivery-claim function used to retry failed/skipped reminders without duplicating reminders already queued or sent.
7. Run `supabase/update-27.sql` in SQL Editor. It creates the account streak tables and authenticated merge function.
8. Run `supabase/update-29.sql` in SQL Editor (or rerun it if it was already applied). Its final section adds the independent `competition_reminders` opt-in and the private deduplication table. This is safe to rerun.
9. Update/redeploy the existing Edge Function using `supabase/functions/study-reminders/index.ts`. The scheduler now sends Daily Challenge opening/closing alerts as well as daily-practice reminders.
10. Add these Edge Function secrets (the Brevo API key is private; never put it in GitHub or chat):
   - `BREVO_API_KEY` — the API key you already created in Brevo and added to Supabase
   - `BREVO_SENDER_EMAIL` — `study@alexokoh.com.ng`
   - `BREVO_SENDER_NAME` — `DxDrill Study Team`
   - Optional: `DXDRILL_APP_URL` — defaults to the DxDrill practice page
11. Run the appended email-reminder section at the end of `supabase/update-31.sql` (or the equivalent SQL below) in Supabase → SQL Editor to add the email preference and delivery log:
   ```sql
   alter table public.study_reminder_preferences
     add column if not exists email_enabled boolean not null default false;

   create table if not exists public.study_email_reminder_deliveries (
     id bigint generated always as identity primary key,
     user_id uuid not null references auth.users(id) on delete cascade,
     local_date date not null,
     status text not null default 'queued'
       check (status in ('queued','sent','skipped','failed')),
     created_at timestamptz not null default now(),
     sent_at timestamptz,
     error_code text,
     unique (user_id, local_date)
   );
   create index if not exists study_email_reminder_deliveries_status
     on public.study_email_reminder_deliveries(status, created_at);
   alter table public.study_email_reminder_deliveries enable row level security;
   revoke all on public.study_email_reminder_deliveries from public, anon, authenticated;
   grant select, insert, update, delete on public.study_email_reminder_deliveries to service_role;
   grant usage, select on sequence public.study_email_reminder_deliveries_id_seq to service_role;
   ```
12. In DxDrill → Account → Study reminders, users can opt in to **Email study reminders**. This uses the same saved time, weekdays and quiet hours, and sends only to a confirmed account email. It is separate from the push-reminder switch.
10. Run this query in SQL Editor and copy the returned value directly into the Edge Function secret named `REMINDER_CRON_SECRET`:
   ```sql
   select decrypted_secret
   from vault.decrypted_secrets
   where name = 'dxdrill_reminder_cron_secret';
   ``
   Do not put that value in GitHub or send it in chat. Supabase's built-in `SUPABASE_URL`, `SUPABASE_ANON_KEY` and `SUPABASE_SERVICE_ROLE_KEY` environment variables are used by the function; do not expose the service-role key.
13. Sign in to DxDrill → Account → Study reminders. Tick **Daily Challenge alerts** and press **Save schedule**. Then enable notifications on the device if it is not already subscribed. The competition toggle is independent of the daily-practice schedule.

If the function was deployed before the secrets were added, redeploy/restart it if the Dashboard requires that for new secrets to take effect. Check Edge Function logs and Cron job run history if delivery does not work.

## Security and delivery behaviour
- Private VAPID and scheduler secrets stay in Supabase Function Secrets / Vault, never in GitHub.
- Student requests are authenticated against Supabase Auth before subscription data is written.
- Scheduler requests are accepted only with the shared random secret.
- Students can access only their own preferences and subscriptions through RLS; delivery logs are server-managed.
- Each account can receive at most one successful daily-practice reminder per local calendar day, even with multiple devices. Failed/skipped attempts can be reclaimed during the five-minute schedule window; queued/sent attempts remain deduplicated.
- Email study reminders are opt-in separately, use the same schedule and quiet hours, require a confirmed account email, and are deduplicated to one attempt per account/local calendar day. They are sent through Brevo using the configured sender. Email reminders do not require Web Push permission or a push subscription.
- Daily Challenge alerts are opt-in separately. Subscribers are notified approximately 30 minutes before a challenge opens if they have not entered, and approximately 30 minutes before it closes if they have an unfinished attempt. Each alert is deduplicated per user, competition and alert type. Quiet hours suppress alerts; a suppressed alert is not sent later.
- Expired subscriptions (push service HTTP 404/410) are deleted.
- Quiet hours and weekday preferences are evaluated in the saved IANA time zone.
- Streak dates are merged by account and Lagos calendar date, so practice on multiple devices cannot count the same day twice. Offline qualifying dates sync after the account reconnects.
- Push delivery is best-effort and depends on browser/OS support, connectivity and notification settings. It is not guaranteed to arrive at an exact minute.

## Platform notes
- iOS/iPadOS Web Push requires DxDrill to be installed as a Home Screen web app and supported OS versions (16.4+).
- Browser notification permission is requested only after an explicit user action.
- Supabase quotas and plan limits should be checked in the project dashboard; this design does not guarantee zero cost.

## Streak direction
Keep local recording and offline display, but introduce account-synced daily progress as the cross-device source of truth. Preserve the five-question daily threshold. Migrate the existing local history carefully and deduplicate by event ID/day so a device switch or offline replay cannot inflate the streak.
