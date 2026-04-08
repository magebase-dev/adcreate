defmodule AutopublishAiWeb.CoreComponents do
  @moduledoc "Shared minimal component set for scaffolded LiveViews."

  use Phoenix.Component
  use Gettext, backend: AutopublishAiWeb.Gettext

  import SaladUI.Button

  alias Phoenix.LiveView.JS

  attr :title, :string, required: true
  attr :subtitle, :string, default: nil
  slot :inner_block

  @spec page_shell(map()) :: Phoenix.LiveView.Rendered.t()
  def page_shell(assigns) do
    ~H"""
    <section class="page-shell">
      <header class="page-shell__header">
        <div class="page-shell__heading">
          <p class="page-shell__eyebrow type-mono">Workspace</p>
          <h1 class="page-shell__title type-display">{@title}</h1>
          <p :if={@subtitle} class="page-shell__subtitle">{@subtitle}</p>
        </div>
      </header>
      <div class="page-shell__frame">
        {render_slot(@inner_block)}
      </div>
    </section>
    """
  end

  attr :id, :string, default: "flash-group"
  attr :flash, :map, required: true

  @spec flash_group(map()) :: Phoenix.LiveView.Rendered.t()
  def flash_group(assigns) do
    ~H"""
    <div id={@id} class="salad-flash-group" aria-live="polite" aria-atomic="true">
      <.flash kind={:info} title={gettext("Info")} flash={@flash} />
      <.flash kind={:error} title={gettext("Error")} flash={@flash} />
    </div>
    """
  end

  attr :id, :string, default: nil
  attr :flash, :map, default: %{}
  attr :title, :string, default: nil
  attr :kind, :atom, values: [:info, :error], doc: "used for styling and flash lookup"

  attr :timeout, :integer,
    default: 5_000,
    doc: "auto-dismiss timeout in milliseconds; set to 0 to disable"

  attr :rest, :global, doc: "the arbitrary HTML attributes to add to the flash container"

  slot :inner_block, doc: "the optional inner block that renders the flash message"

  @spec flash(map()) :: Phoenix.LiveView.Rendered.t()
  def flash(assigns) do
    assigns = assign_new(assigns, :id, fn -> "flash-#{assigns.kind}" end)

    ~H"""
    <div
      :if={message = render_slot(@inner_block) || Phoenix.Flash.get(@flash, @kind)}
      id={@id}
      data-flash-auto-dismiss={@timeout}
      role={if @kind == :error, do: "alert", else: "status"}
      aria-live={if @kind == :error, do: "assertive", else: "polite"}
      class={[
        "salad-flash",
        @kind == :info && "salad-flash--info",
        @kind == :error && "salad-flash--error"
      ]}
      {@rest}
    >
      <div class="salad-flash__content">
        <p :if={@title} class="salad-flash__title"><%= @title %></p>
        <p class="salad-flash__message"><%= message %></p>
      </div>

      <button
        type="button"
        phx-click={JS.push("lv:clear-flash", value: %{key: @kind}) |> JS.hide(to: "##{@id}")}
        class="salad-flash__close"
        aria-label={gettext("Dismiss notification")}
      >
        <span aria-hidden="true">×</span>
      </button>
    </div>
    """
  end

  attr :type, :string, default: "button"

  attr :variant, :string,
    default: "primary",
    values: ~w(primary secondary ghost dark lime violet danger neutral)

  attr :size, :string, default: "md", values: ~w(sm md)
  attr :href, :string, default: nil
  attr :navigate, :string, default: nil
  attr :patch, :string, default: nil
  attr :class, :string, default: nil
  attr :id, :string, default: nil
  attr :name, :string, default: nil
  attr :value, :string, default: nil
  attr :form, :string, default: nil
  attr :target, :string, default: nil
  attr :rel, :string, default: nil
  attr :download, :string, default: nil
  attr :disabled, :boolean, default: false
  attr :pill, :boolean, default: false
  attr :rest, :global

  slot :inner_block, required: true

  @spec salad_button(map()) :: Phoenix.LiveView.Rendered.t()
  def salad_button(assigns) do
    button_variant = button_variant(assigns.variant)
    button_size = button_size(assigns.size)

    assigns =
      assign(assigns, :classes, [
        "salad-button",
        "salad-button--#{assigns.variant}",
        "salad-button--#{assigns.size}",
        assigns.pill && "salad-button--pill",
        assigns.class
      ])
      |> assign(:button_variant, button_variant)
      |> assign(:button_size, button_size)

    ~H"""
    <.link
      :if={@href || @navigate || @patch}
      id={@id}
      href={@href}
      navigate={@navigate}
      patch={@patch}
      target={@target}
      rel={@rel}
      download={@download}
      class={@classes}
      {@rest}
    >
      {render_slot(@inner_block)}
    </.link>

    <.button
      :if={is_nil(@href) and is_nil(@navigate) and is_nil(@patch)}
      id={@id}
      type={@type}
      name={@name}
      value={@value}
      form={@form}
      disabled={@disabled}
      variant={@button_variant}
      size={@button_size}
      class={@classes}
      {@rest}
    >
      {render_slot(@inner_block)}
    </.button>
    """
  end

  @spec button_variant(String.t()) :: String.t()
  defp button_variant("secondary"), do: "secondary"
  defp button_variant("ghost"), do: "ghost"
  defp button_variant("danger"), do: "destructive"
  defp button_variant(_), do: "default"

  @spec button_size(String.t()) :: String.t()
  defp button_size("sm"), do: "sm"
  defp button_size(_), do: "default"

  attr :field, :any, required: true

  @spec field_errors(map()) :: Phoenix.LiveView.Rendered.t()
  def field_errors(assigns) do
    ~H"""
    <div :if={show_field_errors?(@field)} class="form-field-errors" role="alert" aria-live="polite">
      <p :for={message <- field_error_messages(@field)} class="form-field-errors__item"><%= message %></p>
    </div>
    """
  end

  @spec show_field_errors?(any()) :: boolean()
  defp show_field_errors?(field) do
    field_form_action(field) != nil and field_error_messages(field) != []
  end

  @spec field_error_messages(any()) :: [String.t()]
  defp field_error_messages(%{errors: errors}) when is_list(errors) do
    Enum.map(errors, fn
      {message, opts} -> translate_error({message, opts})
      message -> to_string(message)
    end)
  end

  defp field_error_messages(_field), do: []

  @spec field_form_action(any()) :: term() | nil
  defp field_form_action(%{form: %{source: %{action: action}}}), do: action

  defp field_form_action(_field), do: nil

  @spec translate_error({String.t(), keyword()}) :: String.t()
  defp translate_error({message, opts}) do
    if count = opts[:count] do
      Gettext.dngettext(AutopublishAiWeb.Gettext, "errors", message, message, count, opts)
    else
      Gettext.dgettext(AutopublishAiWeb.Gettext, "errors", message, opts)
    end
  end
end
