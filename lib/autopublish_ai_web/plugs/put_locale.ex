defmodule AutopublishAiWeb.Plugs.PutLocale do
  @moduledoc "Resolves the request locale from params, session, and Accept-Language headers."

  import Plug.Conn

  alias AutopublishAiWeb.Locale

  @spec init(term()) :: term()
  def init(opts), do: opts

  @spec call(Plug.Conn.t(), term()) :: Plug.Conn.t()
  def call(conn, _opts) do
    conn = fetch_query_params(conn)

    locale =
      Locale.resolve(
        Map.get(conn.params, "locale"),
        get_session(conn, :locale),
        get_req_header(conn, "accept-language")
      )
      |> Locale.put_locale()

    conn
    |> put_session(:locale, locale)
    |> assign(:locale, locale)
  end
end
