import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { sendPushNotification } from "npm:@mmmike/web-push/send";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-reminder-secret",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
};
function reply(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });
}
function errorDetails(error: unknown) {
  if (error && typeof error === "object") {
    const value = error as Record<string, unknown>;
    return {
      message: typeof value.message === "string" ? value.message : "Unknown error",
      code: typeof value.code === "string" ? value.code : undefined,
      details: typeof value.details === "string" ? value.details : undefined,
      hint: typeof value.hint === "string" ? value.hint : undefined,
      name: typeof value.name === "string" ? value.name : undefined,
    };
  }
  return { message: String(error) };
}
function localParts(date: Date, zone: string) {
  const values = new Intl.DateTimeFormat("en-GB", {
    timeZone: zone, year: "numeric", month: "2-digit", day: "2-digit",
    hour: "2-digit", minute: "2-digit", weekday: "short", hourCycle: "h23",
  }).formatToParts(date);
  const out: Record<string, string> = {};
  values.forEach((p) => { if (p.type !== "literal") out[p.type] = p.value; });
  const weekdays: Record<string, number> = { Mon: 1, Tue: 2, Wed: 3, Thu: 4, Fri: 5, Sat: 6, Sun: 7 };
  return { date: out.year + "-" + out.month + "-" + out.day, time: out.hour + ":" + out.minute, day: weekdays[out.weekday] };
}
function withinScheduleWindow(now: string, scheduled: string) {
  const [nh, nm] = now.split(":").map(Number);
  const [sh, sm] = scheduled.slice(0, 5).split(":").map(Number);
  const delta = (nh * 60 + nm) - (sh * 60 + sm);
  return delta >= 0 && delta < 5;
}
function sameSecret(a: string, b: string) {
  if (!a || a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}
function inQuiet(now: string, start: string | null, end: string | null) {
  if (!start || !end) return false;
  const n = now.slice(0, 5), a = start.slice(0, 5), b = end.slice(0, 5);
  if (a === b) return true;
  return a < b ? n >= a && n < b : n >= a || n < b;
}


function adaptiveReminder(lastActivityAt: string | undefined, now: Date) {
  // Suppress only when the user studied within two hours before their scheduled reminder.
  // Activity from the previous day should not cancel today's reminder.
  if (lastActivityAt) {
    const elapsed = Math.max(0, now.getTime() - new Date(lastActivityAt).getTime());
    if (elapsed < 2 * 60 * 60 * 1000) return { suppress: true, title: "", body: "", subject: "" };
    const inactiveDays = Math.floor(elapsed / (24 * 60 * 60 * 1000));
    if (inactiveDays <= 2) return {
      suppress: false, title: "A little DxDrill revision?",
      body: "Ready for a little revision today? A few questions can help keep things fresh.",
      subject: "A little DxDrill revision?"
    };
    if (inactiveDays <= 6) return {
      suppress: false, title: "Let's get back to it",
      body: "It's been a few days. A short DxDrill session is a simple way to get your study rhythm going again.",
      subject: "Your next DxDrill session is waiting"
    };
    return {
      suppress: false, title: "Your DxDrill study space is ready",
      body: "Whenever you're ready, DxDrill is here. Start with a few questions and build from there—no pressure.",
      subject: "Ready when you are — DxDrill"
    };
  }
  // No recorded activity in the 90-day lookback (or no history): use a gentle welcome-back message.
  return {
    suppress: false, title: "Your DxDrill study space is ready",
    body: "Ready to practise today? A few questions are a good place to start.",
    subject: "A little DxDrill study reminder"
  };
}

async function sendDueReminders() {
  const url = Deno.env.get("SUPABASE_URL")!;
  const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const vapidPublic = Deno.env.get("VAPID_PUBLIC_KEY") || "";
  const vapidPrivate = Deno.env.get("VAPID_PRIVATE_KEY") || "";
  const vapidSubject = Deno.env.get("VAPID_SUBJECT") || "";
  if (!vapidPublic || !vapidPrivate || !vapidSubject) return reply({ error: "VAPID keys or contact subject missing" }, 503);
  const db = createClient(url, service, { auth: { persistSession: false } });
  const { data: prefs, error: prefError } = await db.from("study_reminder_preferences")
    .select("user_id,local_time,timezone,days_of_week,quiet_start,quiet_end,enabled,competition_reminders,email_enabled,competition_email_enabled");
  if (prefError) {
    console.error("Reminder preference scan failed", errorDetails(prefError));
    return reply({ error: "Could not load reminder schedules" }, 500);
  }
  // Use completed MCQ answers and T/F attempts as the signal for meaningful study.
  // If the activity RPC is unavailable, fail open and preserve the existing reminder behaviour.
  const { data: activityRows, error: activityError } = await db.rpc("reminder_latest_study_activity");
  const activityByUser = new Map<string, string>();
  if (activityError) console.error("Adaptive reminder activity lookup failed; using standard reminders", activityError.message);
  else for (const row of (activityRows || [])) activityByUser.set(row.user_id, row.last_activity_at);
  const now = new Date();
  let checked = 0, sent = 0, skipped = 0, failed = 0;
  for (const pref of (prefs || [])) {
    if (!pref.enabled) continue;
    let local;
    try { local = localParts(now, pref.timezone); } catch { failed++; continue; }
    checked++;
    if (!withinScheduleWindow(local.time, String(pref.local_time))) continue;
    if (!(pref.days_of_week || []).includes(local.day)) continue;
    if (inQuiet(local.time, pref.quiet_start, pref.quiet_end)) continue;
    const adaptive = adaptiveReminder(activityByUser.get(pref.user_id), now);
    if (adaptive.suppress) { skipped++; continue; }
    // Atomically create today's delivery or reclaim a previous failed/skipped attempt.
    // Existing queued/sent rows remain protected against duplicate sends.
    const { data: deliveryId, error: claimError } = await db.rpc("claim_study_reminder_delivery", {
      p_user_id: pref.user_id,
      p_reminder_type: "daily_practice",
      p_local_date: local.date,
    });
    if (claimError) {
      console.error("Could not claim reminder delivery", claimError.message);
      skipped++;
      continue;
    }
    if (!deliveryId) { skipped++; continue; }
    const { data: subs, error: subError } = await db.from("study_push_subscriptions")
      .select("id,endpoint,p256dh,auth").eq("user_id", pref.user_id);
    if (subError || !subs?.length) {
      await db.from("study_reminder_deliveries").update({ status: "skipped", error_code: "no_subscription" }).eq("id", deliveryId);
      skipped++; continue;
    }
    let delivered = 0, gone = 0;
    for (const sub of subs) {
      try {
        const ok = await sendPushNotification(
          { endpoint: sub.endpoint, keys: { p256dh: sub.p256dh, auth: sub.auth } },
          { title: adaptive.title, body: adaptive.body, url: "./#practice" },
          { publicKey: vapidPublic, privateKey: vapidPrivate, subject: vapidSubject, ttl: 3600, urgency: "normal" },
        );
        if (ok) {
          delivered++;
          await db.from("study_push_subscriptions").update({ last_success_at: new Date().toISOString() }).eq("id", sub.id);
        } else {
          gone++;
          await db.from("study_push_subscriptions").delete().eq("id", sub.id);
        }
      } catch (e) { console.error("Push delivery failed", String(e).slice(0, 160)); }
    }
    if (delivered > 0) {
      await db.from("study_reminder_deliveries").update({ status: "sent", sent_at: new Date().toISOString() }).eq("id", deliveryId);
      sent++;
    } else {
      await db.from("study_reminder_deliveries").update({ status: "failed", error_code: gone ? "expired_subscription" : "push_failed" }).eq("id", deliveryId);
      failed++;
    }
  }
  let competition = { sent: 0, skipped: 0 };
  try { competition = await sendCompetitionReminders(db, prefs || [], { publicKey: vapidPublic, privateKey: vapidPrivate, subject: vapidSubject }); }
  catch (e) { console.error("Competition reminder scan failed", errorDetails(e)); failed++; }
  let email = { sent: 0, skipped: 0, failed: 0 };
  try { email = await sendEmailReminders(db, prefs || [], now, activityByUser); }
  catch (e) { console.error("Email reminder scan failed", errorDetails(e)); email.failed++; }
  let competitionEmail = { sent: 0, skipped: 0, failed: 0 };
  try { competitionEmail = await sendCompetitionEmailReminders(db, prefs || [], now); }
  catch (e) { console.error("Competition email scan failed", errorDetails(e)); competitionEmail.failed++; }
  const summary = { ok: true, checked, sent, skipped, failed, competition, competitionEmail, email };
  console.log("Study reminder run completed", summary);
  return reply(summary);
}



async function sendEmailReminders(db: any, prefs: any[], now: Date, activityByUser: Map<string, string>) {
  const apiKey = Deno.env.get("BREVO_API_KEY") || "";
  const senderEmail = Deno.env.get("BREVO_SENDER_EMAIL") || "";
  const senderName = Deno.env.get("BREVO_SENDER_NAME") || "DxDrill Study Team";
  if (!apiKey || !senderEmail) return { sent: 0, skipped: 0, failed: 0 };
  const appUrl = Deno.env.get("DXDRILL_APP_URL") || "https://oasis-blue.github.io/dxdrill/#practice";
  let sent = 0, skipped = 0, failed = 0;
  for (const pref of prefs) {
    if (pref.email_enabled !== true) continue;
    let local;
    try { local = localParts(now, pref.timezone); } catch { skipped++; continue; }
    if (!withinScheduleWindow(local.time, String(pref.local_time))) continue;
    if (!(pref.days_of_week || []).includes(local.day)) continue;
    if (inQuiet(local.time, pref.quiet_start, pref.quiet_end)) continue;
    const adaptive = adaptiveReminder(activityByUser.get(pref.user_id), now);
    if (adaptive.suppress) { skipped++; continue; }

    const { data: claimed, error: claimError } = await db.from("study_email_reminder_deliveries")
      .insert({ user_id: pref.user_id, local_date: local.date, status: "queued" })
      .select("id").maybeSingle();
    if (claimError || !claimed) { skipped++; continue; }

    try {
      const { data: authResult, error: authError } = await db.auth.admin.getUserById(pref.user_id);
      const account = authResult?.user;
      if (authError || !account?.email || !account.email_confirmed_at) {
        await db.from("study_email_reminder_deliveries")
          .update({ status: "skipped", error_code: "no_verified_email" }).eq("id", claimed.id);
        skipped++;
        continue;
      }
      const response = await fetch("https://api.brevo.com/v3/smtp/email", {
        method: "POST",
        headers: { "accept": "application/json", "api-key": apiKey, "content-type": "application/json" },
        body: JSON.stringify({
          sender: { name: senderName, email: senderEmail },
          to: [{ email: account.email }],
          subject: adaptive.subject,
          textContent: adaptive.body + "\n\nStart practising on DxDrill: " + appUrl + "\n\nYou can change or turn off email reminders in DxDrill → Account → Study reminders.",
          htmlContent: '<p>' + adaptive.body + '</p><p><a href="' + appUrl + '">Start practising</a></p><p style="color:#666;font-size:13px">You can change or turn off email reminders in DxDrill → Account → Study reminders.</p>',
        }),
      });
      if (!response.ok) {
        const detail = (await response.text()).slice(0, 300);
        console.error("Brevo rejected study reminder", response.status, detail);
        await db.from("study_email_reminder_deliveries")
          .update({ status: "failed", error_code: "brevo_http_" + response.status }).eq("id", claimed.id);
        failed++;
        continue;
      }
      await db.from("study_email_reminder_deliveries")
        .update({ status: "sent", sent_at: new Date().toISOString() }).eq("id", claimed.id);
      sent++;
    } catch (e) {
      console.error("Email reminder delivery failed", String(e).slice(0, 200));
      await db.from("study_email_reminder_deliveries")
        .update({ status: "failed", error_code: "email_send_failed" }).eq("id", claimed.id);
      failed++;
    }
  }
  return { sent, skipped, failed };
}


async function sendCompetitionEmailReminders(db: any, prefs: any[], now: Date) {
  const apiKey = Deno.env.get("BREVO_API_KEY") || "";
  const senderEmail = Deno.env.get("BREVO_SENDER_EMAIL") || "";
  if (!apiKey || !senderEmail) return { sent: 0, skipped: 0, failed: 0 };
  const senderName = Deno.env.get("BREVO_SENDER_NAME") || "DxDrill Study Team";
  const from = new Date(now.getTime() + 30 * 60 * 1000).toISOString();
  const to = new Date(now.getTime() + 35 * 60 * 1000).toISOString();
  const { data: comps, error } = await db.from("competitions").select("id,name,opens_at,closes_at")
    .or("and(opens_at.gte." + from + ",opens_at.lt." + to + "),and(closes_at.gte." + from + ",closes_at.lt." + to + ")");
  if (error) {
    console.error("Competition email schedule query failed", {
      ...errorDetails(error), from, to, table: "competitions",
    });
    throw error;
  }
  let sent = 0, skipped = 0, failed = 0;
  for (const comp of (comps || [])) {
    const opening = new Date(comp.opens_at).getTime() > now.getTime();
    const kind = opening ? "competition_opening" : "competition_closing";
    const { data: entries, error: entryError } = await db.from("competition_entries").select("user_id,finished_at").eq("competition_id", comp.id);
    if (entryError) {
      console.error("Competition email entry query failed", {
        ...errorDetails(entryError), competitionId: comp.id, table: "competition_entries",
      });
      skipped++;
      continue;
    }
    const entryMap = new Map((entries || []).map((e: any) => [e.user_id, e]));
    const targets = prefs.filter((p: any) => p.competition_email_enabled === true &&
      (opening ? !entryMap.has(p.user_id) : entryMap.has(p.user_id) && !entryMap.get(p.user_id)?.finished_at));
    for (const pref of targets) {
      let local; try { local = localParts(now, pref.timezone); } catch { skipped++; continue; }
      if (inQuiet(local.time, pref.quiet_start, pref.quiet_end)) { skipped++; continue; }
      const { data: claim, error: claimError } = await db.from("competition_email_reminder_deliveries")
        .insert({ user_id: pref.user_id, competition_id: comp.id, reminder_type: kind, status: "queued" }).select("id").maybeSingle();
      if (claimError || !claim) { skipped++; continue; }
      try {
        const { data: authData, error: authError } = await db.auth.admin.getUserById(pref.user_id);
        const account = authData?.user;
        if (authError || !account?.email || !account.email_confirmed_at) {
          await db.from("competition_email_reminder_deliveries").update({ status: "skipped", error_code: "no_verified_email" }).eq("id", claim.id);
          skipped++; continue;
        }
        const appUrl = (Deno.env.get("DXDRILL_APP_URL") || "https://oasis-blue.github.io/dxdrill/#competitions").replace(/#.*$/, "#competitions");
        const message = opening ? comp.name + " opens in about 30 minutes. Get ready to take part." : comp.name + " closes in about 30 minutes. You have not finished your attempt yet.";
        const response = await fetch("https://api.brevo.com/v3/smtp/email", { method: "POST",
          headers: { "accept": "application/json", "api-key": apiKey, "content-type": "application/json" },
          body: JSON.stringify({ sender: { name: senderName, email: senderEmail }, to: [{ email: account.email }],
            subject: opening ? "A DxDrill Daily Challenge is opening soon" : "Your DxDrill Daily Challenge closes soon",
            textContent: message + "\n\nOpen DxDrill: " + appUrl + "\n\nManage challenge email reminders in Account → Study reminders.",
            htmlContent: '<div style="font-family:Arial,sans-serif;max-width:560px;margin:auto;color:#172033"><h2 style="color:#2457c5">DxDrill Daily Challenge</h2><p>' + message + '</p><p><a href="' + appUrl + '">Open Daily Challenge</a></p><p style="font-size:13px;color:#667085">Manage or turn off challenge emails in Account → Study reminders.</p></div>'
          }) });
        if (!response.ok) {
          await db.from("competition_email_reminder_deliveries").update({ status: "failed", error_code: "brevo_http_" + response.status }).eq("id", claim.id);
          failed++; continue;
        }
        await db.from("competition_email_reminder_deliveries").update({ status: "sent", sent_at: new Date().toISOString() }).eq("id", claim.id);
        sent++;
      } catch (e) {
        console.error("Competition email delivery failed", String(e).slice(0, 180));
        await db.from("competition_email_reminder_deliveries").update({ status: "failed", error_code: "email_send_failed" }).eq("id", claim.id);
        failed++;
      }
    }
  }
  return { sent, skipped, failed };
}

async function sendCompetitionReminders(db: any, prefs: any[], vapid: { publicKey: string; privateKey: string; subject: string }) {
  const now = Date.now();
  const from = new Date(now + 30 * 60 * 1000).toISOString();
  const to = new Date(now + 35 * 60 * 1000).toISOString();
  const { data: comps, error } = await db.from("competitions")
    .select("id,name,opens_at,closes_at")
    .or("and(opens_at.gte." + from + ",opens_at.lt." + to + "),and(closes_at.gte." + from + ",closes_at.lt." + to + ")");
  if (error) {
    console.error("Competition push schedule query failed", {
      ...errorDetails(error), from, to, table: "competitions",
    });
    throw error;
  }
  let sent = 0, skipped = 0;
  for (const comp of (comps || [])) {
    const opensSoon = new Date(comp.opens_at).getTime() > now;
    const kind = opensSoon ? "competition_opening" : "competition_closing";
    const { data: entries, error: entryError } = await db.from("competition_entries")
      .select("user_id,finished_at").eq("competition_id", comp.id);
    if (entryError) {
      console.error("Competition push entry query failed", {
        ...errorDetails(entryError), competitionId: comp.id, table: "competition_entries",
      });
      skipped++;
      continue;
    }
    const entryByUser = new Map((entries || []).map((entry: any) => [entry.user_id, entry]));
    const targets = (prefs || []).filter((pref: any) => pref.competition_reminders === true &&
      (opensSoon ? !entryByUser.has(pref.user_id) : entryByUser.has(pref.user_id) && !entryByUser.get(pref.user_id)?.finished_at));
    for (const pref of targets) {
      let local;
      try { local = localParts(new Date(), pref.timezone); } catch { skipped++; continue; }
      if (inQuiet(local.time, pref.quiet_start, pref.quiet_end)) { skipped++; continue; }
      const { data: claimed, error: claimError } = await db.from("competition_reminder_deliveries")
        .insert({ user_id: pref.user_id, competition_id: comp.id, reminder_type: kind, status: "queued" })
        .select("id").maybeSingle();
      if (claimError || !claimed) { skipped++; continue; }
      const { data: subs, error: subError } = await db.from("study_push_subscriptions")
        .select("id,endpoint,p256dh,auth").eq("user_id", pref.user_id);
      if (subError || !subs?.length) {
        await db.from("competition_reminder_deliveries").update({ status: "skipped", error_code: "no_subscription" }).eq("id", claimed.id);
        skipped++; continue;
      }
      let delivered = 0;
      for (const sub of subs) {
        try {
          const ok = await sendPushNotification(
            { endpoint: sub.endpoint, keys: { p256dh: sub.p256dh, auth: sub.auth } },
            { title: opensSoon ? "Daily Challenge opens soon" : "Daily Challenge closes soon",
              body: opensSoon ? comp.name + " opens in about 30 minutes. Get ready!" : comp.name + " closes in about 30 minutes. Finish your attempt if you have not already.",
              url: "./#competitions" },
            { ...vapid, ttl: 3600, urgency: "normal" },
          );
          if (ok) { delivered++; await db.from("study_push_subscriptions").update({ last_success_at: new Date().toISOString() }).eq("id", sub.id); }
          else await db.from("study_push_subscriptions").delete().eq("id", sub.id);
        } catch (err) { console.error("Competition reminder push failed", String(err).slice(0, 160)); }
      }
      await db.from("competition_reminder_deliveries").update({
        status: delivered ? "sent" : "failed",
        sent_at: delivered ? new Date().toISOString() : null,
        error_code: delivered ? null : "push_failed",
      }).eq("id", claimed.id);
      if (delivered) sent++; else skipped++;
    }
  }
  return { sent, skipped };
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  let body: any = null;
  if (req.method === "POST") {
    try { body = await req.json(); } catch { return reply({ error: "Invalid JSON" }, 400); }
    if (body?.action === "run") {
      const expected = Deno.env.get("REMINDER_CRON_SECRET") || "";
      const supplied = req.headers.get("x-reminder-secret") || "";
      if (!sameSecret(supplied, expected)) return reply({ error: "Unauthorized scheduler" }, 401);
      return await sendDueReminders();
    }
    if (body?.action !== "subscribe" && body?.action !== "test") return reply({ error: "Unsupported action" }, 400);
    if (body?.action === "subscribe" && !body.subscription) return reply({ error: "Missing subscription" }, 400);
  } else if (req.method !== "GET") return reply({ error: "Method not allowed" }, 405);

  const url = Deno.env.get("SUPABASE_URL")!;
  const anon = Deno.env.get("SUPABASE_ANON_KEY")!;
  const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const publicKey = Deno.env.get("VAPID_PUBLIC_KEY") || "";
  const token = (req.headers.get("Authorization") || "").replace(/^Bearer\s+/i, "");
  if (!token) return reply({ error: "Sign in required" }, 401);
  const authClient = createClient(url, anon, { auth: { persistSession: false }, global: { headers: { Authorization: "Bearer " + token } } });
  const { data: authData, error: authError } = await authClient.auth.getUser(token);
  if (authError || !authData.user) return reply({ error: "Invalid session" }, 401);
  if (req.method === "GET") {
    if (!publicKey) return reply({ error: "Push keys are not configured" }, 503);
    return reply({ publicKey });
  }
  if (body?.action === "test") {
    const privateKey = Deno.env.get("VAPID_PRIVATE_KEY") || "";
    const subject = Deno.env.get("VAPID_SUBJECT") || "";
    if (!publicKey || !privateKey || !subject) return reply({ error: "Push delivery is not fully configured" }, 503);
    const admin = createClient(url, service, { auth: { persistSession: false } });
    const { data: subs, error: subError } = await admin.from("study_push_subscriptions")
      .select("id,endpoint,p256dh,auth").eq("user_id", authData.user.id);
    if (subError) return reply({ error: "Could not load this device subscription" }, 500);
    if (!subs?.length) return reply({ error: "No subscribed device was found. Enable reminders first." }, 404);
    let delivered = 0;
    for (const sub of subs) {
      try {
        const ok = await sendPushNotification(
          { endpoint: sub.endpoint, keys: { p256dh: sub.p256dh, auth: sub.auth } },
          { title: "DxDrill test notification", body: "Your device is ready to receive study reminders.", url: "./#account" },
          { publicKey, privateKey, subject, ttl: 3600, urgency: "normal" },
        );
        if (ok) {
          delivered++;
          await admin.from("study_push_subscriptions").update({ last_success_at: new Date().toISOString() }).eq("id", sub.id);
        } else {
          await admin.from("study_push_subscriptions").delete().eq("id", sub.id);
        }
      } catch (e) { console.error("Test push delivery failed", String(e).slice(0, 160)); }
    }
    return delivered ? reply({ ok: true, delivered }) : reply({ error: "Push could not be delivered. Check Edge Function logs and subscription status." }, 502);
  }
  const sub = body.subscription;
  if (typeof sub.endpoint !== "string" || !sub.endpoint.startsWith("https://") ||
      typeof sub.keys?.p256dh !== "string" || typeof sub.keys?.auth !== "string" ||
      sub.endpoint.length > 2048 || sub.keys.p256dh.length > 256 || sub.keys.auth.length > 256) {
    return reply({ error: "Invalid push subscription" }, 400);
  }
  const admin = createClient(url, service, { auth: { persistSession: false } });
  const { error } = await admin.from("study_push_subscriptions").upsert({
    user_id: authData.user.id, endpoint: sub.endpoint, p256dh: sub.keys.p256dh, auth: sub.keys.auth,
    user_agent: typeof body.userAgent === "string" ? body.userAgent.slice(0, 500) : "",
    updated_at: new Date().toISOString(),
  }, { onConflict: "endpoint" });
  if (error) return reply({ error: "Could not save this device subscription" }, 500);
  return reply({ ok: true });
});
