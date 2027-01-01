# Files are only added through FilesController, which checks who is asking. This built-in route would take them from anyone.
Rails.application.config.to_prepare do
  ActiveStorage::DirectUploadsController.prepend_before_action { head :not_found }
end
