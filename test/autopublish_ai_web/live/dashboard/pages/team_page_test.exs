defmodule AutopublishAiWeb.Dashboard.Pages.TeamPageTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias AutopublishAiWeb.Dashboard.Pages.TeamPage

  defp team_invite_form do
    to_form(%{"email" => "", "role" => "member"}, as: :team_invite)
  end

  test "renders a seat-limit banner for starter workspaces at capacity" do
    html =
      render_component(&TeamPage.page_team/1, %{
        team_invite_open: false,
        team_invite_form: team_invite_form(),
        team_members: [
          %{
            name: "Owner",
            email: "owner@example.com",
            role: "owner",
            status: "active",
            joined_at: nil
          }
        ],
        pending_team_invites: [],
        seat_summary: %{
          used: 1,
          limit: 1,
          at_capacity?: true,
          upgrade_label: "Upgrade to Pro",
          note: "Starter includes 1 seat. Pro keeps 1 seat. Scale starts at 20 seats."
        }
      })

    assert html =~ "1 of 1 seats used"
    assert html =~ "Seat limit reached"
    assert html =~ "Upgrade to Pro"
    assert html =~ "Starter includes 1 seat"
  end

  test "renders extra-seat math for scale add-on states" do
    html =
      render_component(&TeamPage.page_team/1, %{
        team_invite_open: false,
        team_invite_form: team_invite_form(),
        team_members: [],
        pending_team_invites: [],
        seat_summary: %{
          used: 22,
          limit: 24,
          at_capacity?: false,
          upgrade_label: "Manage add-ons",
          note: "2 extra sites active. Each extra Scale site unlocks +2 seats."
        }
      })

    assert html =~ "22 of 24 seats used"
    assert html =~ "2 extra sites active"
    assert html =~ "+2 seats"
    assert html =~ "Manage add-ons"
  end
end
