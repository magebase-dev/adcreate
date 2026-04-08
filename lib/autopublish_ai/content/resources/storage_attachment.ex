defmodule AutopublishAi.Content.Resources.StorageAttachment do
  @moduledoc "AshStorage attachment join records for article media."

  use Ash.Resource,
    domain: AutopublishAi.Content,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshStorage.AttachmentResource]

  postgres do
    table "storage_attachments"
    repo AutopublishAi.Repo
  end

  attachment do
    blob_resource(AutopublishAi.Content.Resources.StorageBlob)
    belongs_to_resource(:article, AutopublishAi.Content.Resources.Article)
  end

  attributes do
    uuid_primary_key :id
  end
end
