defmodule AutopublishAi.Cldr do
  @moduledoc "CLDR backend for ex_money currency formatting."

  use Cldr,
    default_locale: "en",
    locales: ["en"],
    otp_app: :autopublish_ai,
    providers: [Cldr.Number, Money]
end
