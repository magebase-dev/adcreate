defmodule AutopublishAiWeb.ErrorHTML do
  @moduledoc false

  use AutopublishAiWeb, :html

  @spec render(String.t(), map()) :: Phoenix.HTML.safe()
  def render(template, _assigns) do
    template
    |> Phoenix.Controller.status_message_from_template()
    |> Phoenix.HTML.html_escape()
  end
end
