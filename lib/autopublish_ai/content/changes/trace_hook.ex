defmodule AutopublishAi.Content.Changes.TraceHook do
  @moduledoc "Adds before_action telemetry/tracing hooks for Ash create/update actions."

  use Ash.Resource.Change

  require Ash.Tracer

  @impl true
  @spec change(Ash.Changeset.t(), keyword(), map()) :: Ash.Changeset.t()
  def change(changeset, _opts, _context) do
    Ash.Changeset.before_action(changeset, fn current_changeset ->
      tracer = get_in(current_changeset.context, [:private, :tracer])

      metadata = %{
        resource: inspect(current_changeset.resource),
        action: to_string(current_changeset.action.name)
      }

      Ash.Tracer.span :custom, "autopublish_ai.ash.before_action", tracer do
        Ash.Tracer.telemetry_span [:autopublish_ai, :ash, :before_action], metadata do
          current_changeset
        end
      end
    end)
  end
end
