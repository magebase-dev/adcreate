defmodule AutopublishAiWeb do
  @moduledoc "Entrypoint for defining Phoenix web interfaces such as controllers and LiveViews."

  @spec static_paths() :: [String.t()]
  def static_paths, do: ~w(assets fonts images favicon.ico robots.txt)

  @spec router() :: Macro.t()
  def router do
    quote do
      use Phoenix.Router, helpers: false

      import Plug.Conn
      import Phoenix.Controller
      import Phoenix.LiveView.Router
    end
  end

  @spec controller() :: Macro.t()
  def controller do
    quote do
      use Phoenix.Controller,
        formats: [:html, :json],
        layouts: [html: AutopublishAiWeb.Layouts]

      use Gettext, backend: AutopublishAiWeb.Gettext

      import Plug.Conn
      import AutopublishAiWeb.Locale, only: [localize_path: 1, localize_path: 2]

      unquote(verified_routes())
    end
  end

  @spec live_view() :: Macro.t()
  def live_view do
    quote do
      use Phoenix.LiveView,
        layout: {AutopublishAiWeb.Layouts, :app}

      unquote(html_helpers())
    end
  end

  @spec live_component() :: Macro.t()
  def live_component do
    quote do
      use Phoenix.LiveComponent

      unquote(html_helpers())
    end
  end

  @spec html() :: Macro.t()
  def html do
    quote do
      use Phoenix.Component

      import Phoenix.Controller,
        only: [get_csrf_token: 0, view_module: 1, view_template: 1]

      unquote(html_helpers())
    end
  end

  @spec verified_routes() :: Macro.t()
  def verified_routes do
    quote do
      use Phoenix.VerifiedRoutes,
        endpoint: AutopublishAiWeb.Endpoint,
        router: AutopublishAiWeb.Router,
        statics: AutopublishAiWeb.static_paths()
    end
  end

  @spec html_helpers() :: Macro.t()
  defp html_helpers do
    quote do
      import Phoenix.Component
      import Phoenix.HTML
      use Gettext, backend: AutopublishAiWeb.Gettext

      import AutopublishAiWeb.Locale,
        only: [locale_options: 0, localize_path: 1, localize_path: 2]

      import AutopublishAiWeb.CoreComponents
      import LiveSvelte

      alias Phoenix.LiveView.JS
      alias AutopublishAiWeb.Layouts

      unquote(verified_routes())
    end
  end

  @spec __using__(atom()) :: Macro.t()
  defmacro __using__(which) when is_atom(which) do
    apply(__MODULE__, which, [])
  end
end
