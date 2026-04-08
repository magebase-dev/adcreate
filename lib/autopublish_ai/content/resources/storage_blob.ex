defmodule AutopublishAi.Content.Resources.StorageBlob do
  @moduledoc "AshStorage blob metadata for article attachments."

  use Ash.Resource,
    domain: AutopublishAi.Content,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshStorage.BlobResource]

  postgres do
    table "storage_blobs"
    repo AutopublishAi.Repo
  end

  blob do
  end

  attributes do
    uuid_primary_key :id
  end
end
