import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-tester-announcement-secret",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
function reply(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}
function sameSecret(a: string, b: string) {
  if (!a || !b || a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}
function escapeHtml(value: string) {
  return value.replace(/[&<>"']/g, (char) => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
  })[char]!);
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply({ error: "POST required" }, 405);

  const expected = Deno.env.get("TESTER_ANNOUNCEMENT_SECRET") || "";
  const supplied = req.headers.get("x-tester-announcement-secret") || "";
  if (!sameSecret(supplied, expected)) return reply({ error: "Unauthorized" }, 401);

  let body: any;
  try { body = await req.json(); } catch { return reply({ error: "Invalid JSON" }, 400); }
  if (body?.action !== "send" || body?.confirm !== true) {
    return reply({
      error: "Explicit confirmation required",
      instruction: 'POST {"action":"send","confirm":true} to dispatch. No emails have been sent.',
    }, 400);
  }

  const apiKey = Deno.env.get("BREVO_API_KEY") || "";
  const senderEmail = Deno.env.get("BREVO_SENDER_EMAIL") || "";
  const senderName = Deno.env.get("BREVO_SENDER_NAME") || "DxDrill Study Team";
  const supabaseUrl = Deno.env.get("SUPABASE_URL") || "";
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
  if (!apiKey || !senderEmail || !supabaseUrl || !serviceKey) {
    return reply({ error: "Required Supabase or Brevo secrets are missing" }, 503);
  }

  const db = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false } });
  const campaignId = "daily-reminder-rollout-2026-12";
  const appUrl = Deno.env.get("DXDRILL_APP_URL") || "https://oasis-blue.github.io/dxdrill/";
  let page = 1, sent = 0, skipped = 0, failed = 0, eligible = 0;
  const errors: string[] = [];

  while (true) {
    const { data, error } = await db.auth.admin.listUsers({ page, perPage: 1000 });
    if (error) return reply({ error: "Could not load confirmed accounts", detail: error.message }, 500);
    const users = data.users || [];
    if (!users.length) break;

    for (const user of users) {
      if (user.deleted_at || !user.email || !user.email_confirmed_at) continue;
      eligible++;
      const email = user.email.trim().toLowerCase();
      const { data: claim, error: claimError } = await db
        .from("tester_announcement_deliveries")
        .insert({ campaign_id: campaignId, email, user_id: user.id, status: "queued" })
        .select("id").maybeSingle();

      if (claimError) {
        if (claimError.code === "23505") {
          skipped++;
          continue;
        }
        console.error("Tester announcement claim failed", claimError.code, claimError.message);
        return reply({
          error: "Could not create delivery claim; no email was sent to this account",
          code: claimError.code,
          detail: claimError.message,
          eligibleConfirmedAccounts: eligible,
          sent,
          skippedAlreadyClaimedOrDuplicate: skipped,
          failed,
        }, 500);
      }
      if (!claim) {
        return reply({
          error: "Delivery claim returned no row; stopping to prevent an untracked email",
          eligibleConfirmedAccounts: eligible,
          sent,
          skippedAlreadyClaimedOrDuplicate: skipped,
          failed,
        }, 500);
      }

      try {
        const message = "We've enabled daily study reminder emails to help you stay consistent with your preparation. You'll now receive a study reminder at 9:00 AM WAT every day. You can change your reminder preferences or turn email reminders off at any time by visiting Account → Study reminders and saving your preferences.";
        const response = await fetch("https://api.brevo.com/v3/smtp/email", {
          method: "POST",
          headers: { "accept": "application/json", "api-key": apiKey, "content-type": "application/json" },
          body: JSON.stringify({
            sender: { name: senderName, email: senderEmail },
            to: [{ email }],
            subject: "A little DxDrill update — your daily study reminders",
            textContent: "Hi!\n\nA little update from the DxDrill team!\n\n" + message +
              "\n\nThank you for being part of the DxDrill testing community. Your feedback and continued use help us make DxDrill better.\n\nHappy studying!\n\nThe DxDrill Team\n\n" + appUrl,
            htmlContent: '<div style="font-family:Arial,sans-serif;line-height:1.6;max-width:580px;margin:auto;color:#172033"><p>Hi!</p><p>A little update from the DxDrill team!</p><p>We\'ve enabled daily study reminder emails to help you stay consistent with your preparation.</p><p>You\'ll now receive a study reminder at <strong>9:00 AM WAT every day</strong>.</p><p>You can change your reminder preferences or turn email reminders off at any time by visiting <strong>Account → Study reminders and saving your preferences.</strong></p><p>Thank you for being part of the DxDrill testing community. Your feedback and continued use help us make DxDrill better.</p><p>Happy studying!</p><p><strong>The DxDrill Team</strong></p><p><a href="' + escapeHtml(appUrl) + '">Open DxDrill</a></p></div>',
          }),
        });
        if (!response.ok) {
          const detail = (await response.text()).slice(0, 250);
          console.error("Brevo announcement rejection", response.status, detail);
          await db.from("tester_announcement_deliveries")
            .update({ status: "failed", error_code: "brevo_http_" + response.status }).eq("id", claim.id);
          failed++;
          if (errors.length < 5) errors.push(email + ": Brevo HTTP " + response.status);
          continue;
        }
        await db.from("tester_announcement_deliveries")
          .update({ status: "sent", sent_at: new Date().toISOString() }).eq("id", claim.id);
        sent++;
      } catch (error) {
        console.error("Tester announcement send failed", String(error).slice(0, 180));
        await db.from("tester_announcement_deliveries")
          .update({ status: "failed", error_code: "send_failed" }).eq("id", claim.id);
        failed++;
        if (errors.length < 5) errors.push(email + ": send failed");
      }
    }
    if (users.length < 1000) break;
    page++;
  }

  return reply({ ok: true, campaignId, eligibleConfirmedAccounts: eligible, sent, skippedAlreadyClaimedOrDuplicate: skipped, failed, errors });
});
