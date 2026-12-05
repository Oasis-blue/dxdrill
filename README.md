# DxDrill

Practice questions and live quiz rounds for medical students. Topics follow the MDCN curriculum guidelines (Chapter 6 and Table 6:3) and cover every subject: the preclinical subjects (anatomy, physiology, biochemistry, behavioural sciences), pharmacology, pathology and the clinical subjects. Only some topics have questions so far.

It is a plain website: HTML, CSS, JavaScript and JSON files. There is nothing to install and no build step.

## MB Exam Tracker

The standalone MB Exam Tracker is available at [`mb-tracker/mb-tracker.html`](mb-tracker/mb-tracker.html). It tracks Anatomy, Physiology and Biochemistry revision with a four-level mastery scale and a date-based study plan. Each topic can launch DxDrill Study mode or Exam mode through a draft topic crosswalk. Practice attempts remain in DxDrill's existing learning history; tracker mastery is stored locally under separate keys and is never changed automatically. See [`docs/MB_TRACKER_INTEGRATION.md`](docs/MB_TRACKER_INTEGRATION.md) and the three subject coverage audits for limitations and content priorities.

## Put it online for free (GitHub Pages)

1. On GitHub, create a new repository (for example `dxdrill`). Make it Public.
2. Open the repository, choose **Add file → Upload files**, and drag in everything from this folder (the `index.html` file, and the `css`, `js` and `data` folders). Click **Commit changes**.
3. Go to **Settings → Pages**. Under "Build and deployment", set Source to **Deploy from a branch**, choose branch **main** and folder **/ (root)**, then Save.
4. After a minute or two the site appears at `https://YOUR-USERNAME.github.io/dxdrill/`. That address is what you link to from Freebuff.

Netlify alternative: sign in at netlify.com, choose **Add new site → Deploy manually**, and drag this whole folder onto the page.

The site must be opened from a web address. Double-clicking `index.html` on your computer will not load the questions.

## Add questions

Each topic has one file in `data/questions/`, named after the topic id (for example `phys-muscle.json`). The topic ids are in `data/curriculum.json`.

```json
{
  "topic": "phys-muscle",
  "questions": [
    {
      "id": "mus-062",
      "type": "mcq",
      "level": 2,
      "sub": "Ch 32 Neuromuscular junction",
      "q": "The question text?",
      "options": ["Correct answer", "Wrong 1", "Wrong 2", "Wrong 3"],
      "answer": 0,
      "explain": "Why the answer is right.",
      "open": {
        "q": "Standalone version of the question, with no reference to options.",
        "accept": ["alternative wording 1", "alternative wording 2"]
      },
      "verified": false
    }
  ]
}
```

- `answer` is the position of the correct option in `options`, counting from 0. The site shuffles the options when it shows them.
- `level` is 1 (core), 2 (applied) or 3 (challenge).
- `sub` is an optional section name used for filtering and for the results chart.
- `open` is for hall mode rounds with no answer options. `q` must make sense on its own (no "which of the following"). `accept` lists other answers the quizmaster should accept, and is shown as "Also accept". Add `"a"` inside `open` if the answer should read differently without options. If a question only works with options (a "which is NOT" or ordering question), leave `open` out and add `"optionsOnly": true`. Such questions are skipped in no-options rounds and always show their options in mixed rounds.
- Every `id` must be unique across all files.
- Set `"verified": true` once a lecturer or senior student has checked the question.

For a topic that has no file yet, create `data/questions/<topic-id>.json` and add its name (without `.json`) to the `questions` list in `data/manifest.json`.

## Add True/False stems

1. Give the AI `docs/tf-master-prompt.md`, `docs/topic-ids.txt` and `data/curriculum.json`. Add source notes if you want the questions based strictly on them.
2. Open `tf-checker.html` on the live site (add `/tf-checker.html` to the address) and paste the AI's JSON.
3. Fix errors, review warnings, and download `tf-core-expansion.json`.
4. Upload it to `data/questions/tf-core-expansion.json`. This file is already listed in `data/manifest.json`, so no manifest edit is needed.

The checker assigns unique IDs, validates curriculum topic IDs, 4–5 statements, Boolean answers, explanations, HTTPS references and duplicate stem wording. It forces imported stems to remain unverified. It does not establish medical accuracy or confirm that a source supports a claim; that still needs source-by-source review.

## Add describe-it and explain-it terms

Terms live in files like `data/terms-muscle.json`. Each one has a `topic`, a `term`, three `clues` (vague first, easy last, none containing the term) and a `forbidden` list of words the explainer must avoid. Add new term files to the `terms` list in `data/manifest.json`.

## Classes

The class list (U20 to U26) is in `data/curriculum.json` under `classes`. U25 has no name yet. In hall mode setup, open **Class names** to rename any class. That change is saved in the browser on that device only. Edit `curriculum.json` to change it for everyone until accounts are added.

## Study groups

Signed-in students can create a study group from **Play → Study groups** and invite classmates with its 8-character code. Group members can see the group roster and each member’s correct MCQ responses over the rolling last 7 days. The group creator can set a shared weekly target. Group details and contribution totals are visible only to members. Apply `supabase/update-29.sql` once in the Supabase SQL Editor to enable this feature.

## Hall mode answer format

Rapid fire, Question board and Everyone answers each have an **Answer format** setting: always show options, no options (open answers) or mixed.

## Adding questions with another AI

1. Open `docs/master-prompt.md`, paste the prompt into the AI, and fill in the topic id (from `docs/topic-ids.txt`), the number of questions and your notes.
2. Open `checker.html` on your live site (add `/checker.html` to the address), paste the AI's reply and click **Check it**.
3. Fix anything it lists, download the files it gives you, and upload them to the same folders on GitHub.

## Accounts and leaderboards (Supabase)

1. In Supabase, open **SQL Editor → New query**, paste all of `supabase/setup.sql`, and click **Run**.
2. Open **Authentication → Sign In / Providers → Email** and turn **Confirm email** off. Supabase's built-in email sender allows only a few emails an hour, so with confirmation on, most of a class cannot sign up.
3. Open **Authentication → URL Configuration** and set the Site URL to your GitHub Pages address.
4. Upload this folder to GitHub again, then sign up on the live site.
5. Make yourself admin: after signing up, open the commented admin-bootstrap statement in `supabase/setup.sql` (search for `YOUR-EMAIL-HERE`). Replace the placeholder with your sign-up email, remove the leading `--` from that SQL statement, and run **that statement by itself** in Supabase SQL Editor. Do not rerun the full setup file just to promote the admin. As admin you can rename classes from the Account page.

The project URL and publishable key are in `js/cloud.js`. The publishable key is meant to be public. Never put the `service_role` key anywhere in this folder.

Points are different MCQ questions answered correctly plus distinct True/False stems fully answered with at least 60% correct. Repeats do not add points. True/False activity syncs when a student is signed in; offline attempts stay queued on the device until they can sync. Practice leaderboard points are derived from browser-submitted MCQ and True/False result records; a determined student can manipulate those practice points. This limitation is separate from timed competitions and Live Rooms, which use protected question tables and server-side RPC marking.

The account page shows combined personal MCQ and True/False progress, strongest topics and topics needing attention (at least five combined responses, with weak topics below 70%), recent synced practice, and 14-day activity and topic trends. Existing MCQ answer history is grouped by topic using the current question-bank topic map. Run `supabase/update-21.sql` to enable the progress dashboard and `supabase/update-23.sql` for 14-day analytics; fresh installations can use `supabase/setup.sql`.

## What is in the app

- **Timed examinations:** separate exam mode with saved attempts, a countdown, question navigation, review flags and answer review. Students can now build papers by subject or topic, use Basic Sciences, Preclinical, Clinical Sciences or Full Curriculum presets, choose paper length and time per question, and select balanced-by-topic or fully random question distribution. Results include subject/topic performance breakdowns, and the latest 15 completed papers are saved on the device with reopenable answer reviews. Before final submission, candidates get a paper checklist with unanswered/flagged status and direct navigation back to each question.
- **Practice:** study mode (explains each answer) and exam mode (marks at the end), topic and custom scopes, mistake review, priority revision from missed questions and weak topics, unanswered-question discovery, a daily revision plan, and local recovery of unfinished sessions. Per-question attempt history and unanswered coverage are device-specific; signed-in topic analytics and mistake review sync through the account.
- **Flashcards**, with a six-box spaced-repetition schedule (1, 2, 4, 8, 16 and 32 days), missed-card retries and a Stop session button. Signed-in users can sync review boxes and due dates across devices after running `supabase/update-28.sql`; the device copy remains available offline.
- **Hall mode:** one screen, a quizmaster and teams. Rounds: rapid fire, question board, everyone answers, describe it (all teams at once, earlier guess scores more) and explain it (team by team, with forbidden words). It includes an answer key for the quizmaster.
- **Quizmaster phone (optional):** in Hall mode, tap **Link a phone**. The shared screen then shows only questions, and the phone (`#remote`, no sign-in needed) shows answers and the Got it / Missed buttons. It needs internet on both devices and is controlled by a short code. Without it, Hall mode works offline as before.
- **Live quiz rooms:** players sign in and join with a 5-character code. Team rooms are supported. The host can open a read-only **big screen** (`#screen?c=CODE`, no sign-in needed) for a projector.
- **Debates, polls, challenges (competitions), leaderboards, classes and accounts.**
- **Home page extras:** real counts of students and answers (shown only above a minimum size, never padded), a sign-in card and a feedback toast.
- **Admin only (you):** a features and analytics workspace with learner activity, MCQ and True/False participation, topic coverage, most-missed questions, question-quality flags, visitor trends and page usage. Activity and visitor reports can be exported as CSV. Admin account shortcuts lead to member management, reported questions, student feedback and the error-reporting dashboard. Error codes and reporting behaviour are documented in `docs/error-management.md`; apply `supabase/update-30.sql` to enable central error reports. Visitors who do not sign in appear in visit counts, but their answers stay on their own device.
- **First-time tips** for each feature, and a short splash screen on every load.

## Releasing an update

1. For an existing database, apply only the incremental migration(s) required by the features being deployed, in dependency order. Never rerun the full setup script on a live database.
2. For a fresh database, run `supabase/setup.sql` once. It includes the base schema and the database changes needed by the current application, including the institution foundation, study features, error reporting, Learning Library, True/False sync, idempotent MCQ sync, competition reminder support, year-selectable Wrapped, Academic Age and competition-integrity safeguards. The consolidated setup includes updates 24, 26–38, 40–43, 47 and 49–58. Update 48 is superseded by update 49, which also returns the account creation date to the signed-in user's own Wrapped response.
3. Updates 25, 39 and 44–46 are deliberately not part of the default fresh setup. Update 25 needs the deployed reminder Edge Function, matching Vault secret and pg_cron/pg_net configuration; update 39 is a one-off correction for one specifically identified legacy Anatomy collection; update 44 is a one-time opt-in rollout for existing testers; updates 45–46 are only for a separate tester-announcement campaign. Follow `docs/STUDY_REMINDERS.md` before enabling scheduled reminders. **Do not run numbered migrations again after setup.sql on a fresh database.**
4. Upload or merge the tested application files to GitHub. Each release must change `VERSION` in `sw.js`, which tells installed browsers to fetch the new files. If an installed copy looks old, refresh once or twice.
5. For an existing live database, the later migrations relevant to the current application are update 42 (idempotent MCQ attempt sync), update 43 (competition email-reminder delivery ledger), update 47 (private latest-study-activity function for adaptive reminders), update 49 (legacy 2026 Wrapped RPC), update 50 (Wrapped feature switch), and update 58 (year-selectable Annual Wrapped), update 51 (Academic Age leaderboard), update 52 (competition question-bank integrity and input validation), and update 53 (ordered option preservation, duplicate-import rejection, competition-creation locking and historical-attempt preservation), update 55 (per-challenge answer-review policy and Daily Challenge participation analytics), and update 56 (safe admin editing of competition pools and scheduled challenges). Apply update 58 before using year-selectable Annual Wrapped. Apply update 57 (multi-pool competitions and scalable pool management) before using multi-pool challenge creation; fresh installs include it in `supabase/setup.sql`. Apply update 55 before deploying the matching competition client; fresh installs include it in `supabase/setup.sql`. Apply update 42 before deploying the matching MCQ sync client, and apply updates 52 and 53 before relying on the hardened competition-bank behaviour. Apply update 56 before using the competition admin edit tools. Apply only migrations that match the features being deployed; do not run updates 44–46 as routine upgrades. Update 42 is additive: existing answer rows are retained, old clients may continue inserting rows with a null attempt ID, and new clients use a unique attempt ID to make retries safe. Never commit a Supabase service-role key or other secret to this repository.

## Product focus

DxDrill's primary job is helping medical students learn and assess themselves against the curriculum. Keep the main journey simple: **Home → Practice or Exam**. The **Play** hub is the secondary destination for Hall mode, competitions, Live Rooms, peer challenges, study groups, debates and polls. Resources support learning; leaderboards and Wrapped are supporting feedback, not the product's main purpose. Avoid adding another top-level destination when an existing hub or workflow can contain it.

When prioritising work, prefer question-bank completeness, answer accuracy, explanations, curriculum mapping, exam reliability, accessibility and offline consistency over adding new activity types.

## Social learning hub

The **Play** page groups solo revision, timed competitions and class activities in one place. **Live rooms** includes two distinct formats: quizmaster-led rooms for hosted class sessions, and student-led peer challenges for friends to compete on a chosen topic. Study Groups, Debates and Polls are also linked from the same hub. Feature visibility remains controlled by the admin settings; the hub does not replace or merge the underlying activity systems.

## Peer challenges
Signed-in students can create live peer challenges from the Live quiz page when the `friends` feature is enabled. Challenges can target an individual curriculum topic or a whole subject, use MCQ or term-clue rounds, and be shared by room code or WhatsApp invite. Finished results show the live leaderboard and can be shared as a friendly score challenge; the shared text contains the score/rank and a link back to Live, not private account identifiers. No additional database migration is required for the sharing improvements.

## What this version does not do yet

- Live rooms, the big screen, the quizmaster phone and accounts need the internet. Practice and Hall mode without a phone work offline.
- Practice points and practice leaderboards remain client-submitted and are not authoritative; do not use them for high-stakes rankings or prizes. Timed competitions and Live Rooms are server-marked, but they are not a guarantee against collusion, multiple accounts or other forms of organised cheating.
- It has not been tested with a large crowd yet, and rooms update by polling every couple of seconds, so there is a small lag.
- Questions are generated with AI and unverified until marked.

Ideas for later: histology picture questions, viva and clerking practice, a custom domain.


## Daily Challenge analytics and answer review
Competition creation includes an optional per-challenge setting to let each student review their own completed attempt immediately, while the leaderboard remains hidden until closing. It is off by default; without it, answer review opens after the challenge closes. The admin competitions page reports the last 90 days of Daily Challenge entries, completions, completion rate and weighted average score. Existing databases should run `supabase/update-55.sql`; fresh installs use `supabase/setup.sql`.

## Admin analytics workspace
The admin workspace groups feature visibility, learning activity, question-quality checks and visitor reporting in one place. Activity exports include the loaded summary, learner participation, topic coverage and most-missed question IDs; visitor exports include daily and page-level totals. Exports are generated in the browser from the data already loaded for the admin. No new database migration is required for the admin workspace improvements.

## Reliability and admin audit

The 28 November 2026 source-code audit records offline sync safeguards, account progress, practice persistence, feedback/report handling, admin activity and remaining live-verification checks: [App reliability and admin audit](docs/audits/APP_RELIABILITY_AND_ADMIN_AUDIT_2026-11-28.md).

## Review mistakes
Signed-in learners can review MCQs previously answered incorrectly. The list syncs across devices, uses the current question bank for full question content and explanations, and removes questions from active review after a later correct answer. Run `supabase/update-22.sql` after update-21 for existing databases; fresh installs use `supabase/setup.sql`.


## Personal learning analytics
The account dashboard includes a 14-day activity trend, daily practice totals, activity in the last 7 days, active days, and topic accuracy comparisons between the latest and preceding 14-day periods. Trends require recorded activity in both periods. Existing databases should run `supabase/update-23.sql` after update-22; fresh installs use `supabase/setup.sql`.

## Streaks, priority revision and achievements
The Home page includes a Lagos-calendar study streak, a browsable qualifying-day calendar and streak milestones. A day qualifies after five completed practice questions. Signed-in streak days sync to the account. The Practice picker offers mistake review and priority revision; priority revision combines previously missed MCQs with questions from synced topics below 70% after at least five combined MCQ and True/False responses. Student achievements use signed-in, synced MCQ and True/False progress when that account data has loaded, including combined correct responses, response count, accuracy and active topics; otherwise they clearly fall back to practice history saved on the current device. The personal-best streak is merged from the signed-in streak sync. Share cards include the statistic source and never include a student's name, email, class or account identifier. The card shares a PNG where file sharing is supported, otherwise it shares or copies a text summary.

## Study reminders (Web Push)

The opt-in study reminder system is being introduced in stages. The database foundation is in `supabase/update-24.sql`; the scheduled invocation is in `supabase/update-25.sql`. The Account page has schedule and opt-in controls. Reminders remain inactive until the Edge Function and its secrets are configured in Supabase. Reminders are off by default.

The service worker can display a visible push notification and open the relevant DxDrill page when tapped. The authenticated subscription endpoint and scheduled sender are in `supabase/functions/study-reminders/index.ts`; deploy it as the `swift-action` function from the Supabase Dashboard and follow the secret setup in the implementation notes. The feature is not live until the Dashboard configuration and real-device delivery test are complete. Never add VAPID private keys or the Supabase service-role key to this repository.

See [the study reminder implementation notes](docs/STUDY_REMINDERS.md) for the rollout plan and platform requirements. On iPhone/iPad, Web Push requires DxDrill to be installed on the Home Screen on iOS/iPadOS 16.4 or later.
