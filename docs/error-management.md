# DxDrill error management

## Student experience
- Error messages use plain language and give a recovery action.
- A stable error code is shown when an issue is detected; students can copy it or submit a report.
- The global **Report a problem** control is available from any page.
- Reports are kept in a small local queue and synced when the browser is online and the Supabase reporting migration is installed.

## Administrator experience
- Open Account while signed in as an administrator.
- The Admin workspace contains **Error code directory** and **Error reports**.
- The directory reads directly from `DX.errors.registry` and `DX.errors.adminGuidance`; each registered code displays its student-facing message, technical meaning, severity, module, administrator troubleshooting action and count in the currently loaded incident set.
- Search the directory by code, message, module or troubleshooting text.
- Incident reports can be filtered by open, investigating, resolved or all; search the loaded report set by code, module or message.
- Inspect severity, page, app version, browser, sanitized technical detail and student description.
- Update incident status without exposing the report table to direct client queries.

## Canonical error-code registry

The following list is generated from the registry in `js/errors.js`. The administrator directory uses that same registry rather than a separately maintained list.

| Code | Student-facing meaning | Severity | Module |
|---|---|---|---|
| APP-ROUTE-001 | A page could not be opened. | High | Application |
| APP-START-001 | DxDrill could not finish starting. | Critical | Application |
| APP-SCRIPT-001 | A part of DxDrill could not load. | Critical | Application |
| APP-JS-001 | A page encountered an unexpected problem. | High | Application |
| DATA-LOAD-001 | Some learning content could not be loaded. | High | Question bank |
| EXAM-LOAD-001 | Your examination could not be prepared. | High | Examination |
| EXAM-SUBMIT-001 | Your examination could not be submitted yet. | Critical | Examination |
| NET-REQUEST-001 | DxDrill could not complete an online request. | Medium | Network |
| LEARN-PROGRESS-001 | Your synced learning progress could not be loaded. | High | Learning progress |
| DB-RPC-001 | A learning service is not available in the database yet. | High | Database |
| DB-PERMISSION-001 | The database did not allow a learning-progress request. | High | Database |
| AUTH-SESSION-001 | Your sign-in session needs refreshing. | Medium | Authentication |
| REMINDER-TEST-001 | The test notification could not be sent. | Medium | Study reminders |
| CACHE-UPDATE-001 | DxDrill could not finish an application update. | High | Offline support |
| STORAGE-001 | This device could not save some local information. | High | Storage |
| USER-REPORT-001 | A problem was reported by a student. | Low | User report |

## Supabase setup
Run `supabase/update-30.sql` once in the project's Supabase SQL Editor. It creates the private report table and three narrowly scoped RPC functions:
- `submit_error_report`: anonymous or signed-in report submission with per-device rate limiting.
- `admin_error_reports`: administrator-only incident listing.
- `admin_update_error_report`: administrator-only status changes.

The browser does not receive direct read access to the table. The migration stores only the diagnostic fields needed to investigate an issue. Do not add passwords, access tokens, private messages or examination answers to diagnostic context.

## Important operational note
Before the SQL migration is applied, the browser still shows/copies error codes and stores reports locally, but reports cannot reach the central admin dashboard. After applying the migration, pending reports sync on the next online/cloud initialisation.

## Incident analytics (update-31)
- Admin Account → Incident analytics displays aggregate incident counts for 7, 30 or 90 days.
- Metrics include total incidents, open/investigating incidents, critical incidents, distinct signed-in users, distinct device keys, daily trend, most frequent codes and module totals.
- User and device counts are aggregated server-side. The RPC never returns email addresses, user IDs or device keys.
- Apply `supabase/update-31.sql` once in the Supabase SQL Editor. It adds an admin-only aggregate RPC and a date/code index. It does not modify existing incident rows or change the existing submission/report/status RPCs.
- If the migration is not installed, the analytics panel displays a setup message; the error code directory and incident list continue to work.
- Metrics are limited to the selected date window. Anonymous reports contribute to device counts but not signed-in-user counts.
