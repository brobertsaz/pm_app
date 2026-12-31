# shortcut: runs inside the web server, so a restart stops it (starting again carries on). Move to a job server when the app is
# hosted, and encrypt the key and token there: here they are only ever held in memory.
class TrelloDownloadJob < ActiveJob::Base
  self.log_arguments = false # they hold the key and token
  self.queue_adapter = :async # so they are never written to the database, as other jobs are

  def perform(board, key, token) = TrelloDownload.new(board, TrelloClient.new(key, token)).run
end
