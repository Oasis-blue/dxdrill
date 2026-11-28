# DxDrill error management

## Student experience
- Error messages use plain language and give a recovery action.
- A stable error code is shown when an issue is detected; students can copy it or submit a report.
- The global **Report a problem** control is available from any page.
- Reports are kept in a small local queue and synced when the browser is online and the Supabase reporting migration is installed.

## Administrator experience
- Open Account while signed in as an administrator.
- The Admin workspace contains **Error reports**.
- Filter by open, investigating, resolved or all; search the loaded report set by code, module or message.
- Inspect severity, page, app version, browser, sanitized technical detail and student description.
- Update incident status without exposing the report table to direct client queries.

## Error-code registry

| Code | Meaning | Severity |
|---|---|---|
| APP-ROUTE-001 | A route has no registered page module | High |
| APP-START-001 | Application startup failed | Critical |
| APP-SCRIPT-001 | A JavaScript resource failed to load | Critical |
| APP-JS-001 | Unhandled application JavaScript error | High |
| DATA-LOAD-001 | Question-bank loading failed | High |
| EXAM-LOAD-001 | Examination page failed to initialise | High |
| EXAM-SUBMIT-001 | Examination submission action failed | Critical |
| NET-REQUEST-001 | An asynchronous network operation failed | Medium |
| CACHE-UPDATE-001 | Application cache update failed | High |
| STORAGE-001 | Local device storage failed | High |
| USER-REPORT-001 | A student submitted a general problem report | Low |

## Supabase setup
Run `supabase/update-30.sql` once in the project's Supabase SQL Editor. It creates the private report table and three narrowly scoped RPC functions:
- `submit_error_report`: anonymous or signed-in report submission with per-device rate limiting.
- `admin_error_reports`: administrator-only incident listing.
- `admin_update_error_report`: administrator-only status changes.

The browser does not receive direct read access to the table. The migration stores only the diagnostic fields needed to investigate an issue. Do not add passwords, access tokens, private messages or examination answers to diagnostic context.

## Important operational note
Before the SQL migration is applied, the browser still shows/copies error codes and stores reports locally, but reports cannot reach the central admin dashboard. After applying the migration, pending reports sync on the next online/cloud initialisation.
