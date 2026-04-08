defmodule AutopublishAiWeb.DashboardComponents do
  @moduledoc "Reusable function components for dashboard pages."

  use AutopublishAiWeb, :html
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAiWeb.Locale
  import AutopublishAiWeb.UIIcons

  @spec dashboard_path(String.t() | map() | nil, atom() | {atom(), String.t()}) :: String.t()
  def dashboard_path(site, action), do: raw_dashboard_path(site, action) |> Locale.localize_path()

  @spec raw_dashboard_path(String.t() | map() | nil, atom() | {atom(), String.t()}) :: String.t()
  defp raw_dashboard_path(nil, :overview), do: ~p"/dashboard"
  defp raw_dashboard_path(site, :overview), do: ~p"/dashboard?site_id=#{site_route_token(site)}"

  defp raw_dashboard_path(nil, :sites), do: ~p"/dashboard/sites"

  defp raw_dashboard_path(site, :sites),
    do: ~p"/dashboard/sites?site_id=#{site_route_token(site)}"

  defp raw_dashboard_path(nil, :new_site), do: ~p"/dashboard/sites/new"

  defp raw_dashboard_path(site, :site_detail), do: ~p"/dashboard/sites/#{site_route_token(site)}"
  defp raw_dashboard_path(nil, :team), do: ~p"/dashboard/team"
  defp raw_dashboard_path(site, :team), do: ~p"/dashboard/team?site_id=#{site_route_token(site)}"

  defp raw_dashboard_path(nil, :billing), do: ~p"/dashboard/billing"

  defp raw_dashboard_path(site, :billing),
    do: ~p"/dashboard/billing?site_id=#{site_route_token(site)}"

  defp raw_dashboard_path(nil, :settings), do: ~p"/dashboard/settings"

  defp raw_dashboard_path(site, :settings),
    do: ~p"/dashboard/settings?site_id=#{site_route_token(site)}"

  defp raw_dashboard_path(nil, :keyword_research), do: ~p"/dashboard/keyword-research"

  defp raw_dashboard_path(site, :keyword_research),
    do: ~p"/dashboard/sites/#{site_route_token(site)}/keyword-research"

  defp raw_dashboard_path(nil, :articles), do: ~p"/dashboard/articles"

  defp raw_dashboard_path(site, :articles),
    do: ~p"/dashboard/sites/#{site_route_token(site)}/articles"

  defp raw_dashboard_path(nil, :new_article), do: ~p"/dashboard/articles/new"

  defp raw_dashboard_path(site, :new_article),
    do: ~p"/dashboard/sites/#{site_route_token(site)}/articles/new"

  defp raw_dashboard_path(nil, :youtube_to_blog), do: ~p"/dashboard/youtube-to-blog"

  defp raw_dashboard_path(site, :youtube_to_blog),
    do: ~p"/dashboard/sites/#{site_route_token(site)}/youtube-to-blog"

  defp raw_dashboard_path(nil, :auto_blogging), do: ~p"/dashboard/auto-blogging"

  defp raw_dashboard_path(site, :auto_blogging),
    do: ~p"/dashboard/sites/#{site_route_token(site)}/auto-blogging"

  defp raw_dashboard_path(nil, :bulk_generate), do: ~p"/dashboard/bulk-generate"

  defp raw_dashboard_path(site, :bulk_generate),
    do: ~p"/dashboard/sites/#{site_route_token(site)}/bulk-generate"

  defp raw_dashboard_path(nil, :analytics), do: ~p"/dashboard/analytics"

  defp raw_dashboard_path(site, :analytics),
    do: ~p"/dashboard/sites/#{site_route_token(site)}/analytics"

  defp raw_dashboard_path(nil, :brand_analysis), do: ~p"/dashboard/brand-analysis"

  defp raw_dashboard_path(site, :brand_analysis),
    do: ~p"/dashboard/sites/#{site_route_token(site)}/brand-analysis"

  defp raw_dashboard_path(nil, :ai_visibility), do: ~p"/dashboard/ai-visibility"

  defp raw_dashboard_path(site, :ai_visibility),
    do: ~p"/dashboard/sites/#{site_route_token(site)}/ai-visibility"

  defp raw_dashboard_path(nil, :site_inspector), do: ~p"/dashboard/site-inspector"

  defp raw_dashboard_path(site, :site_inspector),
    do: ~p"/dashboard/sites/#{site_route_token(site)}/site-inspector"

  defp raw_dashboard_path(nil, :micro_tools), do: ~p"/dashboard/micro-tools"

  defp raw_dashboard_path(site, :micro_tools),
    do: ~p"/dashboard/sites/#{site_route_token(site)}/micro-tools"

  defp raw_dashboard_path(nil, :site_domains), do: ~p"/dashboard/sites"

  defp raw_dashboard_path(site, :site_domains),
    do: ~p"/dashboard/sites/#{site_route_token(site)}/domains"

  defp raw_dashboard_path(nil, {:micro_tool, slug}), do: ~p"/dashboard/micro-tools/#{slug}"

  defp raw_dashboard_path(site, {:micro_tool, slug}),
    do: ~p"/dashboard/sites/#{site_route_token(site)}/micro-tools/#{slug}"

  defp raw_dashboard_path(site, {:article, article_id}),
    do: ~p"/dashboard/sites/#{site_route_token(site)}/articles/#{article_id}"

  defp raw_dashboard_path(nil, :integrations), do: ~p"/dashboard/integrations"

  defp raw_dashboard_path(site, :integrations),
    do: ~p"/dashboard/sites/#{site_route_token(site)}/integrations"

  defp raw_dashboard_path(nil, {:integration, provider}),
    do: ~p"/dashboard/integrations/#{provider}"

  defp raw_dashboard_path(site, {:integration, provider}),
    do: ~p"/dashboard/sites/#{site_route_token(site)}/integrations/#{provider}"

  @spec site_route_token(String.t() | map()) :: String.t()
  defp site_route_token(%Site{slug: slug}) when is_binary(slug) and slug != "", do: slug
  defp site_route_token(%{slug: slug}) when is_binary(slug) and slug != "", do: slug
  defp site_route_token(%{"slug" => slug}) when is_binary(slug) and slug != "", do: slug
  defp site_route_token(site) when is_binary(site) and site != "", do: site
  defp site_route_token(site), do: raise("site route token is missing a slug: #{inspect(site)}")

  @spec named_lucide_icon?(String.t() | nil) :: boolean()
  defp named_lucide_icon?(name) when is_binary(name) do
    Regex.match?(~r/^[a-z0-9_-]+$/, name)
  end

  defp named_lucide_icon?(_name), do: false

  attr :class, :string, default: nil
  slot :header, required: true
  slot :row

  @spec salad_table(map()) :: Phoenix.LiveView.Rendered.t()
  def salad_table(assigns) do
    ~H"""
    <div class={["salad-table-shell", @class]}>
      <table class="salad-table">
        <thead class="salad-table__head">
          <tr>
            {render_slot(@header)}
          </tr>
        </thead>
        <tbody class="salad-table__body">
          {render_slot(@row)}
        </tbody>
      </table>
    </div>
    """
  end

  # ─── Page Header ─────────────────────────────────────────────────────────────

  attr :title, :string, required: true
  slot :actions

  @spec db_page_header(map()) :: Phoenix.LiveView.Rendered.t()
  def db_page_header(assigns) do
    ~H"""
    <div class="db-page-header">
      <h1 class="db-page-title type-display">{@title}</h1>
      <div :if={@actions != []} class="db-page-header__actions">
        {render_slot(@actions)}
      </div>
    </div>
    """
  end

  attr :help_url, :string, required: true

  @spec db_page_learn_bar(map()) :: Phoenix.LiveView.Rendered.t()
  def db_page_learn_bar(assigns) do
    ~H"""
    <div class="db-info-banner db-page-learn-bar">
      <span>Learn how to use this page</span>
      <.salad_button variant="ghost" size="sm" href={@help_url}>Open guide</.salad_button>
    </div>
    """
  end

  # ─── KPI Card ─────────────────────────────────────────────────────────────────

  attr :label, :string, required: true
  attr :value, :string, required: true
  attr :note, :string, default: nil
  attr :delta, :string, default: nil
  attr :delta_dir, :string, default: "neutral", values: ~w(up down neutral)
  attr :variant, :string, default: "default", values: ~w(default empty)

  @spec db_kpi_card(map()) :: Phoenix.LiveView.Rendered.t()
  def db_kpi_card(assigns) do
    ~H"""
    <div class={"db-kpi-card#{if @variant == "empty", do: " db-kpi-card--empty", else: ""}"}>
      <p class="db-kpi-card__label type-mono">
        {@label}
        <span :if={@delta} class={"db-delta db-delta--#{@delta_dir}"}>{@delta}</span>
      </p>
      <strong class={[
        "db-kpi-card__value",
        if(@variant == "empty", do: "db-kpi-card__value--empty"),
        "type-display"
      ]}>{@value}</strong>
      <span :if={@note} class="db-kpi-card__note">{@note}</span>
    </div>
    """
  end

  # ─── State Card ─────────────────────────────────────────────────────────────

  attr :title, :string, required: true
  attr :body, :string, default: nil
  attr :eyebrow, :string, default: nil
  attr :icon, :string, default: nil
  attr :class, :string, default: nil
  slot :actions
  slot :inner_block

  @spec db_state_card(map()) :: Phoenix.LiveView.Rendered.t()
  def db_state_card(assigns) do
    ~H"""
    <div class={"db-state-card db-card#{if @class, do: " #{@class}", else: ""}"}>
      <div class="db-state-card__head">
        <div class="db-state-card__copy">
          <p :if={@eyebrow} class="db-state-card__eyebrow type-mono">{@eyebrow}</p>
          <div class="db-state-card__title-row">
            <%= if named_lucide_icon?(@icon) do %>
              <.ui_icon name={@icon} class="db-state-card__icon" />
            <% else %>
              <div :if={@icon} class="db-state-card__icon" style="display:grid;place-items:center;">
                <span><%= @icon %></span>
              </div>
            <% end %>
            <h2 class="db-state-card__title type-display">{@title}</h2>
          </div>
          <p :if={@body} class="db-state-card__body">{@body}</p>
        </div>

        <div :if={@actions != []} class="db-state-card__actions">
          {render_slot(@actions)}
        </div>
      </div>

      <div :if={@inner_block != []} class="db-state-card__content">{render_slot(@inner_block)}</div>
    </div>
    """
  end

  # ─── Skeleton Lines ─────────────────────────────────────────────────────────

  attr :count, :integer, default: 3
  attr :class, :string, default: nil

  @spec db_skeleton_lines(map()) :: Phoenix.LiveView.Rendered.t()
  def db_skeleton_lines(assigns) do
    assigns =
      assign(assigns, :widths, ["100%", "82%", "66%", "92%", "74%", "58%"])

    ~H"""
    <div class={"db-skeleton-lines#{if @class, do: " #{@class}", else: ""}"} aria-hidden="true">
      <span
        :for={index <- 0..(@count - 1)}
        class="db-skeleton-line phoenix-shared__skeleton-line"
        style={"--skeleton-width: #{Enum.at(@widths, rem(index, length(@widths)))}"}
      >
      </span>
    </div>
    """
  end

  # ─── Empty State ─────────────────────────────────────────────────────────────

  attr :icon, :string, default: nil
  attr :title, :string, required: true
  attr :body, :string, default: nil
  attr :size, :string, default: "normal", values: ~w(normal sm)
  slot :actions

  @spec db_empty_state(map()) :: Phoenix.LiveView.Rendered.t()
  def db_empty_state(assigns) do
    ~H"""
    <div class={"db-empty-state#{if @size == "sm", do: " db-empty-state--sm", else: ""}"}>
      <%= if named_lucide_icon?(@icon) do %>
        <.ui_icon name={@icon} class="db-empty-state__icon" />
      <% else %>
        <p :if={@icon} class="db-empty-state__icon"><%= @icon %></p>
      <% end %>
      <p class="db-empty-state__title type-display">{@title}</p>
      <p :if={@body} class="db-empty-state__body">{@body}</p>
      <div :if={@actions != []}>{render_slot(@actions)}</div>
    </div>
    """
  end

  # ─── Card ────────────────────────────────────────────────────────────────────

  attr :title, :string, default: nil
  attr :class, :string, default: nil
  slot :header_actions
  slot :inner_block, required: true

  @spec db_card(map()) :: Phoenix.LiveView.Rendered.t()
  def db_card(assigns) do
    ~H"""
    <div class={"db-card#{if @class, do: " #{@class}", else: ""}"}>
      <div :if={@title} class="db-card__header">
        <h2 class="db-card__title type-display">{@title}</h2>
        <div :if={@header_actions != []}>{render_slot(@header_actions)}</div>
      </div>
      {render_slot(@inner_block)}
    </div>
    """
  end

  # ─── Badge ───────────────────────────────────────────────────────────────────

  attr :variant, :string, default: "neutral", values: ~w(neutral lime violet success danger)
  attr :label, :string, required: true

  @spec db_badge(map()) :: Phoenix.LiveView.Rendered.t()
  def db_badge(assigns) do
    ~H"""
    <span class={"db-badge db-badge--#{@variant}"}>{@label}</span>
    """
  end

  # ─── Section Label ───────────────────────────────────────────────────────────

  attr :label, :string, required: true

  @spec db_section_label(map()) :: Phoenix.LiveView.Rendered.t()
  def db_section_label(assigns) do
    ~H"""
    <p class="db-section-label type-mono">{@label}</p>
    """
  end

  # ─── Data Table ──────────────────────────────────────────────────────────────

  attr :columns, :list, required: true
  slot :inner_block, required: true

  @spec db_data_table(map()) :: Phoenix.LiveView.Rendered.t()
  def db_data_table(assigns) do
    ~H"""
    <.salad_table>
      <:header>
        <th :for={col <- @columns}>{col}</th>
      </:header>
      <:row>
        {render_slot(@inner_block)}
      </:row>
    </.salad_table>
    """
  end

  # ─── Pagination ─────────────────────────────────────────────────────────────

  attr :current_page, :integer, default: 1
  attr :page_numbers, :list, default: nil
  attr :previous_page, :integer, default: nil
  attr :next_page, :integer, default: nil
  attr :click_event, :string, default: nil
  attr :previous_loading_text, :string, default: "Loading previous page..."
  attr :next_loading_text, :string, default: "Loading next page..."
  attr :page_loading_text, :string, default: "Loading page..."

  @spec db_table_pagination(map()) :: Phoenix.LiveView.Rendered.t()
  def db_table_pagination(assigns) do
    current_page = Map.get(assigns, :current_page, 1)
    pagination_enabled = not is_nil(Map.get(assigns, :click_event))

    previous_page =
      Map.get(assigns, :previous_page, if(current_page > 1, do: current_page - 1))

    next_page = Map.get(assigns, :next_page)

    page_numbers =
      Map.get(assigns, :page_numbers) ||
        pagination_page_numbers(current_page, previous_page, next_page)

    assigns =
      assigns
      |> assign(:current_page, current_page)
      |> assign(:page_numbers, page_numbers)
      |> assign(:previous_page, previous_page)
      |> assign(:next_page, next_page)
      |> assign(:pagination_enabled, pagination_enabled)

    ~H"""
    <.pagination>
      <.pagination_content>
        <.pagination_item>
          <.pagination_previous
            click_event={@click_event}
            page={@previous_page}
            disabled={is_nil(@previous_page) or not @pagination_enabled}
            loading_text={@previous_loading_text}
          />
        </.pagination_item>

        <.pagination_item :for={page_number <- @page_numbers}>
          <.pagination_link
            click_event={@click_event}
            page={page_number}
            is_active={page_number == @current_page}
            disabled={not @pagination_enabled}
            loading_text={@page_loading_text}
          >
            {page_number}
          </.pagination_link>
        </.pagination_item>

        <.pagination_item :if={@previous_page && @next_page}>
          <.pagination_ellipsis />
        </.pagination_item>

        <.pagination_item>
          <.pagination_next
            click_event={@click_event}
            page={@next_page}
            disabled={is_nil(@next_page) or not @pagination_enabled}
            loading_text={@next_loading_text}
          />
        </.pagination_item>
      </.pagination_content>
    </.pagination>
    """
  end

  @spec pagination_page_numbers(
          non_neg_integer(),
          non_neg_integer() | nil,
          non_neg_integer() | nil
        ) ::
          [non_neg_integer()]
  defp pagination_page_numbers(current_page, previous_page, next_page) do
    [previous_page, current_page, next_page]
    |> Enum.reject(&is_nil/1)
    |> Enum.uniq()
  end

  attr :href, :string, default: "#"
  attr :click_event, :string, default: nil
  attr :page, :integer, default: nil
  attr :disabled, :boolean, default: false
  attr :loading_text, :string, default: "Loading..."

  @spec pagination_previous(map()) :: Phoenix.LiveView.Rendered.t()
  def pagination_previous(assigns) do
    ~H"""
    <button
      class="pagination_previous"
      type="button"
      disabled={@disabled}
      phx-click={if(@click_event && !@disabled, do: @click_event)}
      phx-value-page={if(@click_event && !@disabled, do: @page)}
      phx-disable-with={if(@click_event && !@disabled, do: @loading_text)}
      aria-current={nil}
    >
      Previous
    </button>
    """
  end

  @spec pagination_next(map()) :: Phoenix.LiveView.Rendered.t()
  def pagination_next(assigns) do
    ~H"""
    <button
      class="pagination_next"
      type="button"
      disabled={@disabled}
      phx-click={if(@click_event && !@disabled, do: @click_event)}
      phx-value-page={if(@click_event && !@disabled, do: @page)}
      phx-disable-with={if(@click_event && !@disabled, do: @loading_text)}
      aria-current={nil}
    >
      Next
    </button>
    """
  end

  attr :href, :string, default: "#"
  attr :click_event, :string, default: nil
  attr :page, :integer, default: nil
  attr :loading_text, :string, default: "Loading..."
  attr :is_active, :boolean, default: false
  attr :disabled, :boolean, default: false
  slot :inner_block, required: true

  @spec pagination_link(map()) :: Phoenix.LiveView.Rendered.t()
  def pagination_link(assigns) do
    ~H"""
    <button
      class={["pagination_link", @is_active && "pagination_link--active"]}
      type="button"
      disabled={@disabled}
      phx-click={if(@click_event && !@disabled, do: @click_event)}
      phx-value-page={if(@click_event && !@disabled, do: @page)}
      phx-disable-with={if(@click_event && !@disabled, do: @loading_text)}
      aria-current={if(@is_active, do: "page", else: nil)}
    >
      {render_slot(@inner_block)}
    </button>
    """
  end

  slot :inner_block

  @spec pagination(map()) :: Phoenix.LiveView.Rendered.t()
  def pagination(assigns) do
    ~H"""
    <nav class="pagination" aria-label="Table pagination">
      {render_slot(@inner_block)}
    </nav>
    """
  end

  slot :inner_block, required: true

  @spec pagination_content(map()) :: Phoenix.LiveView.Rendered.t()
  def pagination_content(assigns) do
    ~H"""
    <ul class="pagination_content">
      {render_slot(@inner_block)}
    </ul>
    """
  end

  slot :inner_block, required: true

  @spec pagination_item(map()) :: Phoenix.LiveView.Rendered.t()
  def pagination_item(assigns) do
    ~H"""
    <li class="pagination_item">
      {render_slot(@inner_block)}
    </li>
    """
  end

  @spec pagination_ellipsis(map()) :: Phoenix.LiveView.Rendered.t()
  def pagination_ellipsis(assigns) do
    ~H"""
    <span class="pagination_ellipsis" aria-hidden="true">...</span>
    """
  end

  # ─── Tab Bar ─────────────────────────────────────────────────────────────────

  attr :class, :string, default: nil
  attr :tabs, :list, required: true
  attr :active, :string, required: true
  attr :event, :string, required: true
  attr :param, :string, required: true

  @spec db_tab_bar(map()) :: Phoenix.LiveView.Rendered.t()
  def db_tab_bar(assigns) do
    ~H"""
    <div class={["db-tab-bar", @class]}>
      <%= for {label, value} <- @tabs do %>
        <.salad_button
          class={"db-tab#{if @active == value, do: " db-tab--active", else: ""}"}
          variant="ghost"
          size="sm"
          type="button"
          phx-click={@event}
          phx-value-filter={if @param == "filter", do: value}
          phx-value-tab={if @param == "tab", do: value}
          aria-pressed={@active == value}
        >
          {label}
        </.salad_button>
      <% end %>
    </div>
    """
  end

  # ─── Form Field ──────────────────────────────────────────────────────────────

  attr :label, :string, required: true
  attr :type, :string, default: "text"
  attr :placeholder, :string, default: ""
  attr :name, :string, default: nil

  @spec db_form_field(map()) :: Phoenix.LiveView.Rendered.t()
  def db_form_field(assigns) do
    ~H"""
    <div class="db-form-field">
      <p class="db-label">{@label}</p>
      <input class="db-input" type={@type} name={@name} placeholder={@placeholder} />
    </div>
    """
  end
end
