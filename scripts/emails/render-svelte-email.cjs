#!/usr/bin/env node

const templateKey = process.argv[2];
const rawProps = process.argv[3] || "{}";

const COLORS = {
  background: "#f9f9fb",
  surface: "#ffffff",
  surfaceSoft: "#f4f4f6",
  border: "#e2e2e4",
  borderStrong: "#cfcfd4",
  foreground: "#111111",
  muted: "#444444",
  muted2: "#555555",
  primary: "#c4f82a",
  primaryBorder: "#a9c41d",
  accent: "#6d28d9",
};

if (!templateKey) {
  throw new Error("template key is required");
}

const props = JSON.parse(rawProps);

const templates = {
  password_reset: renderPasswordResetEmail,
  email_confirmation: renderEmailConfirmationEmail,
  team_invitation: renderTeamInvitationEmail,
  welcome: renderWelcomeEmail,
  publish_success: renderPublishSuccessEmail,
  billing_receipt: renderBillingReceiptEmail,
  trial_ending: renderTrialEndingEmail,
  weekly_digest: renderWeeklyDigestEmail,
  feature_announcement: renderFeatureAnnouncementEmail,
  seo_playbook: renderSeoPlaybookEmail,
  plan_upgrade_offer: renderPlanUpgradeOfferEmail,
};

const template = templates[templateKey];

if (!template) {
  throw new Error(`unsupported email template: ${templateKey}`);
}

process.stdout.write(template(props));

function escapeHtml(value) {
  return String(value)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

function escapeAttr(value) {
  return escapeHtml(value);
}

function page({ preview, title, bodyStyle, containerStyle, content }) {
  return `<!doctype html>
<html lang="en">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>${escapeHtml(title)}</title>
  </head>
  <body style="${bodyStyle}">
    <div style="display:none;max-height:0;overflow:hidden;opacity:0;color:transparent;line-height:0;">
      ${escapeHtml(preview)}
    </div>
    <div style="${containerStyle}">
      ${content}
    </div>
  </body>
</html>`;
}

function heading(text) {
  return `<h1 style="font-size:24px;margin:0 0 12px;color:${COLORS.foreground};">${escapeHtml(text)}</h1>`;
}

function paragraph(
  text,
  style = `font-size:16px;line-height:1.6;color:${COLORS.muted};`,
) {
  return `<p style="${style}">${text}</p>`;
}

function button(
  href,
  text,
  backgroundColor = COLORS.primary,
  color = COLORS.foreground,
) {
  return `<a href="${escapeAttr(href)}" style="background:${backgroundColor};color:${color};padding:12px 18px;border-radius:10px;text-decoration:none;display:inline-block;border:1px solid ${COLORS.primaryBorder};font-weight:700;">${escapeHtml(text)}</a>`;
}

function renderPasswordResetEmail({
  reset_url = "#",
  expires_in_minutes = 60,
  user_name = "there",
}) {
  return page({
    preview: "Reset your AutoPublish AI password",
    title: "Reset your AutoPublish AI password",
    bodyStyle: `background:${COLORS.background};padding:24px;`,
    containerStyle: `background:${COLORS.surface};border:1px solid ${COLORS.border};border-radius:12px;padding:24px;max-width:560px;margin:0 auto;`,
    content: `${heading("Reset Password")}
      ${paragraph(`Hi ${escapeHtml(user_name)}, we received a request to reset your password.`)}
      ${button(reset_url, "Reset Password")}
      ${paragraph(`This link expires in ${escapeHtml(expires_in_minutes)} minutes. If you did not request this, ignore this message.`, `font-size:14px;line-height:1.6;color:${COLORS.muted2};`)}
      <hr style="margin:20px 0;border:0;border-top:1px solid ${COLORS.border};" />
      ${paragraph("AutoPublish AI Security", `font-size:12px;color:${COLORS.muted2};`)}
    `,
  });
}

function renderEmailConfirmationEmail({
  confirm_url = "#",
  user_name = "there",
  workspace_name = "your workspace",
}) {
  return page({
    preview: "Confirm your AutoPublish AI account",
    title: "Confirm your AutoPublish AI account",
    bodyStyle: `background:${COLORS.background};padding:24px;`,
    containerStyle: `background:${COLORS.surface};border:1px solid ${COLORS.border};border-radius:12px;padding:24px;max-width:560px;margin:0 auto;`,
    content: `${heading("Confirm your email")}
      ${paragraph(`Hi ${escapeHtml(user_name)}, your AutoPublish AI workspace <strong>${escapeHtml(workspace_name)}</strong> is ready. Confirm this email address to activate sign in.`)}
      ${button(confirm_url, "Confirm Email")}
      ${paragraph("This link expires in 24 hours. If you did not create this account, ignore this message.", `font-size:14px;line-height:1.6;color:${COLORS.muted2};`)}
    `,
  });
}

function renderTeamInvitationEmail({
  accept_url = "#",
  invitee_email = "there",
  inviter_name = "someone",
  role = "member",
  workspace_name = "your workspace",
}) {
  return page({
    preview: "You are invited to join AutoPublish AI",
    title: "You are invited to join AutoPublish AI",
    bodyStyle: `background:${COLORS.background};padding:24px;`,
    containerStyle: `background:${COLORS.surface};border:1px solid ${COLORS.border};border-radius:12px;padding:24px;max-width:560px;margin:0 auto;`,
    content: `${heading("Team Invitation")}
      ${paragraph(`Hi ${escapeHtml(invitee_email)}, ${escapeHtml(inviter_name)} invited you to join <strong>${escapeHtml(workspace_name)}</strong> as <strong>${escapeHtml(role)}</strong>.`)}
      ${button(accept_url, "Accept Invitation")}
      ${paragraph("If you did not expect this invite, you can ignore this message.", `font-size:14px;line-height:1.6;color:${COLORS.muted2};`)}
    `,
  });
}

function renderWelcomeEmail({
  user_name = "there",
  workspace_name = "your workspace",
  dashboard_url = "#",
}) {
  return page({
    preview: "Welcome to AutoPublish AI",
    title: "Welcome to AutoPublish AI",
    bodyStyle: `background:${COLORS.background};padding:24px;`,
    containerStyle: `background:${COLORS.surface};border:1px solid ${COLORS.border};border-radius:12px;padding:24px;max-width:560px;margin:0 auto;`,
    content: `${heading("Welcome, ${escapeHtml(user_name)}")}
      ${paragraph(`Your workspace <strong>${escapeHtml(workspace_name)}</strong> is ready.`)}
      ${paragraph("Start with keyword research, generate briefs, draft articles, then publish at scale.")}
      ${button(dashboard_url, "Open Dashboard")}`,
  });
}

function renderPublishSuccessEmail({
  article_title = "Your article",
  published_url = "#",
  article_slug = "article",
}) {
  return page({
    preview: "Your article is live",
    title: "Your article is live",
    bodyStyle: `background:${COLORS.background};padding:24px;`,
    containerStyle: `background:${COLORS.surface};border:1px solid ${COLORS.border};border-radius:12px;padding:24px;max-width:560px;margin:0 auto;`,
    content: `${heading("Article Published")}
      ${paragraph(`${escapeHtml(article_title)} is now live.`)}
      ${paragraph(`Slug: ${escapeHtml(article_slug)}`, `font-size:14px;color:${COLORS.muted2};`)}
      ${button(published_url, "View Live Post")}`,
  });
}

function renderBillingReceiptEmail({
  amount = "$0.00",
  plan_name = "Plan",
  billing_date = "Today",
}) {
  return page({
    preview: "Your billing receipt",
    title: "Your billing receipt",
    bodyStyle: `background:${COLORS.background};padding:24px;`,
    containerStyle: `background:${COLORS.surface};border:1px solid ${COLORS.border};border-radius:12px;padding:24px;max-width:560px;margin:0 auto;`,
    content: `${heading("Billing Receipt")}
      ${paragraph(`Plan: ${escapeHtml(plan_name)}`)}
      ${paragraph(`Amount: ${escapeHtml(amount)}`)}
      ${paragraph(`Date: ${escapeHtml(billing_date)}`)}`,
  });
}

function renderTrialEndingEmail({
  trial_end_date = "soon",
  upgrade_url = "#",
}) {
  return page({
    preview: "Your trial ends soon",
    title: "Your trial ends soon",
    bodyStyle: `background:${COLORS.background};padding:24px;`,
    containerStyle: `background:${COLORS.surface};border:1px solid ${COLORS.border};border-radius:12px;padding:24px;max-width:560px;margin:0 auto;`,
    content: `${heading("Trial Ending")}
      ${paragraph(`Your trial ends on ${escapeHtml(trial_end_date)}. Upgrade to keep automation running.`)}
      ${button(upgrade_url, "Upgrade Plan")}`,
  });
}

function renderWeeklyDigestEmail({
  top_keyword = "autonomous blogging",
  published_count = 0,
  visibility_score = 0,
}) {
  return page({
    preview: "Your weekly digest",
    title: "Your weekly digest",
    bodyStyle: `background:${COLORS.background};padding:24px;`,
    containerStyle: `background:${COLORS.surface};border:1px solid ${COLORS.border};border-radius:12px;padding:24px;max-width:560px;margin:0 auto;`,
    content: `${heading("Weekly Digest")}
      ${paragraph(`Top keyword trend: ${escapeHtml(top_keyword)}`)}
      ${paragraph(`Articles published: ${escapeHtml(published_count)}`)}
      ${paragraph(`AI visibility score: ${escapeHtml(visibility_score)}`)}`,
  });
}

function renderFeatureAnnouncementEmail({
  value_prop = "New automation features are now available.",
}) {
  return page({
    preview: "New features are live",
    title: "New features are live",
    bodyStyle: `background:${COLORS.background};padding:24px;`,
    containerStyle: `background:${COLORS.surface};border:1px solid ${COLORS.border};border-radius:12px;padding:24px;max-width:560px;margin:0 auto;`,
    content: `${heading("Feature Announcement")}
      ${paragraph(escapeHtml(value_prop))}
      ${paragraph("Try the updated publishing and SEO workflows directly in your dashboard.")}`,
  });
}

function renderSeoPlaybookEmail({
  playbook_name = "AI Search Visibility Playbook",
}) {
  return page({
    preview: "Your SEO playbook",
    title: "Your SEO playbook",
    bodyStyle: `background:${COLORS.background};padding:24px;`,
    containerStyle: `background:${COLORS.surface};border:1px solid ${COLORS.border};border-radius:12px;padding:24px;max-width:560px;margin:0 auto;`,
    content: `${heading("SEO Playbook")}
      ${paragraph(`Your requested playbook is ready: ${escapeHtml(playbook_name)}`)}
      ${paragraph("Use this guide to improve content structure, entity coverage, and schema depth.")}`,
  });
}

function renderPlanUpgradeOfferEmail({
  upgrade_url = "#",
  plan_name = "Advanced",
}) {
  return page({
    preview: "Unlock managed themes",
    title: "Unlock managed themes",
    bodyStyle: `background:${COLORS.background};padding:24px;`,
    containerStyle: `background:${COLORS.surface};border:1px solid ${COLORS.border};border-radius:12px;padding:24px;max-width:560px;margin:0 auto;`,
    content: `${heading("Upgrade Offer")}
      ${paragraph(`Upgrade to ${escapeHtml(plan_name)} to enable managed themes, higher quotas, and stronger SEO defaults.`)}
      ${button(upgrade_url, "Upgrade Now")}`,
  });
}
