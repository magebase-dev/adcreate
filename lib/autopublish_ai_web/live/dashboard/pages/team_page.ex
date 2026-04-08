defmodule AutopublishAiWeb.Dashboard.Pages.TeamPage do
  @moduledoc "Dashboard team page content."

  use AutopublishAiWeb, :html
  import AutopublishAiWeb.DashboardComponents

  attr :team_invite_open, :boolean, default: false
  attr :team_invite_form, :any, required: true
  attr :team_members, :list, default: []
  attr :pending_team_invites, :list, default: []
  attr :seat_summary, :map, default: %{}

  @spec page_team(map()) :: Phoenix.LiveView.Rendered.t()
  def page_team(assigns) do
    ~H"""
    <div class="db-page">
      <.db_page_header title="Team">
        <:actions>
          <.db_page_learn_bar help_url={AutopublishAiWeb.DashboardHelp.article_url(:team)} />
          <.salad_button phx-click="open_team_invite_form" disabled={Map.get(@seat_summary, :at_capacity?, false)}>+ Invite teammate</.salad_button>
        </:actions>
      </.db_page_header>
      <p class="db-page-subtitle">Invite collaborators to your workspace.</p>

      <%= if @seat_summary != %{} do %>
        <div class="db-info-banner db-info-banner--violet team-page__banner">
          <span class="db-domain-banner__text">
            <strong><%= Map.get(@seat_summary, :used, 0) %> of <%= Map.get(@seat_summary, :limit, 0) %> seats used</strong>.
            <%= if Map.get(@seat_summary, :at_capacity?, false), do: " Seat limit reached.", else: " Seats remain available." %>
            <%= Map.get(@seat_summary, :note, "") %>
          </span>
          <.link class="db-info-banner__link" navigate={dashboard_path(nil, :billing)}><%= Map.get(@seat_summary, :upgrade_label, "Manage billing") %> →</.link>
        </div>
      <% end %>

      <.form :if={@team_invite_open} for={@team_invite_form} class="db-card db-card--form team-page__invite-form" phx-change="change_team_invite" phx-submit="invite_teammate">
        <div class="db-card__header">
          <h2 class="db-card__title">Invite teammate</h2>
          <.salad_button variant="ghost" size="sm" phx-click="close_team_invite_form">Close</.salad_button>
        </div>

        <p class="db-label">Email</p>
        <input class="db-input" type="email" name={@team_invite_form[:email].name} value={@team_invite_form[:email].value} placeholder="teammate@example.com" required />
        <.field_errors field={@team_invite_form[:email]} />

        <p class="db-label">Role</p>
        <select class="db-input" name={@team_invite_form[:role].name}>
          <option value="member" selected={@team_invite_form[:role].value == "member"}>Member</option>
          <option value="editor" selected={@team_invite_form[:role].value == "editor"}>Editor</option>
          <option value="admin" selected={@team_invite_form[:role].value == "admin"}>Admin</option>
        </select>
        <.field_errors field={@team_invite_form[:role]} />

        <div class="db-state-card__actions">
          <.salad_button type="submit" phx-disable-with="Adding teammate..." disabled={Map.get(@seat_summary, :at_capacity?, false)}>Add teammate</.salad_button>
        </div>
      </.form>

      <%= if @team_members == [] do %>
        <div class="db-zero-grid">
          <.db_state_card
            eyebrow="Members"
            icon="users-round"
            title="No workspace members yet"
            body="Invite collaborators to build your team."
          >
            <div class="db-state-card__actions">
              <.salad_button phx-click="open_team_invite_form">Invite teammate</.salad_button>
            </div>
          </.db_state_card>
        </div>
      <% else %>
        <div class="db-card team-page__card">
          <div class="db-card__header">
            <h2 class="db-card__title">Members</h2>
            <span class="db-status-pill db-status-pill--neutral"><%= length(@team_members) %> active</span>
          </div>

          <.salad_table class="salad-table-shell--compact">
            <:header>
              <th>Name</th>
              <th>Email</th>
              <th>Role</th>
              <th>Status</th>
              <th>Joined</th>
            </:header>

            <:row :for={member <- @team_members}>
              <tr>
                <td><%= member.name %></td>
                <td><%= member.email %></td>
                <td><%= member.role %></td>
                <td><span class="db-status-pill db-status-pill--success"><%= member.status %></span></td>
                <td><%= format_team_timestamp(member.joined_at) %></td>
              </tr>
            </:row>
          </.salad_table>
        </div>
      <% end %>

      <%= if @pending_team_invites != [] do %>
        <div class="db-card team-page__pending-card">
          <div class="db-card__header">
            <h2 class="db-card__title">Pending invites</h2>
            <span class="db-status-pill db-status-pill--warning"><%= length(@pending_team_invites) %> pending</span>
          </div>

          <.salad_table class="salad-table-shell--compact">
            <:header>
              <th>Email</th>
              <th>Role</th>
              <th>Status</th>
              <th>Invited</th>
            </:header>

            <:row :for={invite <- @pending_team_invites}>
              <tr>
                <td><%= invite.email %></td>
                <td><%= invite.role %></td>
                <td><span class="db-status-pill db-status-pill--warning"><%= invite.status %></span></td>
                <td><%= format_team_timestamp(invite.invited_at) %></td>
              </tr>
            </:row>
          </.salad_table>
        </div>
      <% else %>
        <div class="db-zero-grid">
          <.db_state_card
            eyebrow="Collaboration"
            icon="mail"
            title="No pending invites"
            body="New invitations appear here as soon as they are created."
          >
            <ul class="db-check-list">
              <li>Invite editors and reviewers when the publishing workflow is ready to share.</li>
              <li>Use team roles to separate drafting, approval, and publishing responsibilities.</li>
            </ul>
          </.db_state_card>
        </div>
      <% end %>
    </div>
    """
  end

  @spec format_team_timestamp(DateTime.t() | NaiveDateTime.t() | nil) :: String.t()
  defp format_team_timestamp(nil), do: "-"

  defp format_team_timestamp(%DateTime{} = timestamp) do
    timestamp |> DateTime.to_date() |> Date.to_iso8601()
  end

  defp format_team_timestamp(%NaiveDateTime{} = timestamp) do
    timestamp |> NaiveDateTime.to_date() |> Date.to_iso8601()
  end
end
