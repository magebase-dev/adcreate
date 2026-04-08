defmodule AutopublishAi.Api.ServiceMicroToolsTest do
  use AutopublishAi.DataCase, async: true

  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Api.Service
  alias AutopublishAi.Repo

  defp workspace_context do
    suffix = Integer.to_string(System.unique_integer([:positive]))

    user =
      %User{}
      |> User.create_changeset(%{
        email: "micro-tools-#{suffix}@example.com",
        name: "Micro Tools #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Micro Tools Workspace #{suffix}",
        slug: "micro-tools-workspace-#{suffix}",
        tenant: "micro-tools-workspace-#{suffix}",
        owner_user_id: user.id,
        plan_key: "pro",
        billing_interval: "monthly"
      })
      |> Repo.insert!()

    %{user: user, workspace: workspace}
  end

  defp keyword_density_text(keyword, total_words, count) do
    filler_count = total_words - count

    List.duplicate("lorem", filler_count)
    |> Enum.concat(List.duplicate(String.downcase(keyword), count))
    |> Enum.join(" ")
  end

  test "run_micro_tool returns keyword density output and score" do
    %{user: user, workspace: workspace} = workspace_context()
    text = keyword_density_text("AI", 100, 2)

    assert {:ok, %{output: %{keyword: "AI", count: 2}, score: 100}} =
             Service.run_micro_tool(
               %{workspace_id: workspace.id, user_id: user.id},
               "keyword-density",
               %{"input" => %{"text" => text, "keyword" => "AI"}}
             )
  end

  test "run_micro_tool rejects unsupported tools with not_implemented" do
    %{user: user, workspace: workspace} = workspace_context()

    assert {:error, {:not_implemented, "title-tag-generator"}} =
             Service.run_micro_tool(
               %{workspace_id: workspace.id, user_id: user.id},
               "title-tag-generator",
               %{"input" => %{"text" => "anything"}}
             )
  end
end
