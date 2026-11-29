# Project memory

## Product intent & audience

- DxDrill: a learning/practice app with cloud-synced learning progress and per-user accounts.
- Users sign in; progress data syncs between local storage and a remote database.
- Includes at least two pages: an account page and a practice page, each with progress panels.

## Brand personality & voice

- Technical, diagnostic tone. User-facing errors include reference codes (e.g., `LEARN-PROGRESS-001`) and admin diagnostics.
- Reassuring when non-destructive: clarifies that local data is preserved on sync failures.

## Visual design & UX direction

- Vanilla JS SPA architecture; no framework. Global `window.DX` namespace; module pattern per file (`var DX = window.DX, esc = DX.esc, app;`).
- Rendering via `innerHTML` into a module-scoped `app` element initialized on first page render.
- Progress panels are refreshed reactively when synced data arrives, across multiple pages.
- Error UX: inline error messages with retry prompts and reference codes, not modal blocking.

## Decisions, constraints & rationale

- **Guard page-specific refresh functions** so they no-op when that page hasn't been rendered yet (e.g., `refreshProgress()` early-returns if `app` is undefined). Prevents crashes when cloud data arrives while user is on a different page.
- **Wrap panel refreshes in try/catch** inside `refreshLearningProgressPanels()` so a render error in one panel doesn't cascade into the learning-progress promise chain and get misreported as a data/network failure.
- Removed stale duplicate file `cloud[1].js` (was not loaded but caused confusion).
- Promise chain behavior: synchronous throws inside `.then()` are caught by `.catch()` on the same chain — this caused the original misreported `LEARN-PROGRESS-001`.

## Open questions & assumptions

- Assumed the app is a lightweight vanilla JS SPA with file-based modules (`cloud.js`, `practice.js`, etc.) rather than a bundler/build setup.
- Assumed `DX` is the sole global namespace; unknown if other globals exist.
- No test coverage observed; fixes are manual-verified only.