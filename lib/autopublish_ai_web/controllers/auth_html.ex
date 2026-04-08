defmodule AutopublishAiWeb.AuthHTML do
  @moduledoc "HTML helpers for the auth controller."

  use AutopublishAiWeb, :html

  embed_templates "auth_html/*"

  @doc "Shared left panel rendered on every auth screen."
  def auth_left_panel(assigns) do
    ~H"""
    <div class="auth-split__left">
      <div class="auth-left__upper">
        <a href={localize_path("/")} class="auth-left__logo-row" aria-label={gettext("AutoPublish AI home")}>
          <span class="auth-left__logo-badge" aria-hidden="true">
            <span class="auth-left__logo-mark">AP</span>
          </span>
          <span class="auth-left__wordmark">AutoPublish AI</span>
        </a>

        <div class="auth-left__hero">
          <p class="auth-left__eyebrow"><%= gettext("AI CONTENT ENGINE") %></p>
          <h2 class="auth-left__headline">
            <%= gettext("Publish smarter.") %><br /> <%= gettext("Rank higher.") %>
          </h2>
          <p class="auth-left__subtext">
            <%= gettext("Research, write and auto-publish content that ranks on Google and AI search.") %>
          </p>
        </div>
      </div>

      <div class="auth-left__features">
        <div class="auth-left__feature">
          <span class="auth-left__feature-dot" aria-hidden="true"></span>
          <span class="auth-left__feature-text">
            <%= gettext("Auto-publish to managed blog, WordPress & Shopify") %>
          </span>
        </div>
        <div class="auth-left__feature">
          <span class="auth-left__feature-dot" aria-hidden="true"></span>
          <span class="auth-left__feature-text">
            <%= gettext("AI-optimized for Google and ChatGPT ranked results") %>
          </span>
        </div>
        <div class="auth-left__feature">
          <span class="auth-left__feature-dot" aria-hidden="true"></span>
          <span class="auth-left__feature-text">
            <%= gettext("Manage 20+ client sites from a single dashboard") %>
          </span>
        </div>
      </div>

      <div class="auth-testimonial">
        <p class="auth-testimonial__quote">
          "<%= gettext("Grew from 2 to 18 client sites in 90 days. AutoPublish AI makes agency-scale economics work.") %>"
        </p>
        <div class="auth-testimonial__author">
          <span class="auth-testimonial__author-badge" aria-hidden="true">S</span>
          <div>
            <p class="auth-testimonial__author-name">Sarah Chen</p>
            <p class="auth-testimonial__author-role"><%= gettext("Founder, ContentScale Agency") %></p>
          </div>
        </div>
      </div>
    </div>
    """
  end
end
