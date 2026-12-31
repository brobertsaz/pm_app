# Adds what a Trello export leaves out to an imported board: uploaded files, and comments older than its last 1,000 actions.
# Running it again only adds what is still missing.
class TrelloDownload
  # Longer than one file can take with every retry, so silence means the server was stopped
  STALLED_AFTER = 5.minutes

  class << self
    def progress(board)
      state = board.trello_download
      return { 'state' => 'ready' } if state.nil? && board.cards.where.not(trello_link: nil).exists?
      return state unless state && state['state'] == 'running' && Time.zone.parse(state['at']) < STALLED_AFTER.ago

      state.merge('state' => 'failed', 'error' => 'The download was interrupted. Start it again to carry on.')
    end

    # False if one is already running
    def start(board, key, token)
      claimed = board.with_lock do
        next false if progress(board)&.fetch('state') == 'running'

        board.update!(trello_download: { state: 'running', done: 0, total: 0, files: 0, comments: 0, missed: 0, at: Time.current })
      end
      TrelloDownloadJob.perform_later(board, key, token) if claimed
      claimed
    end
  end

  def initialize(board, client)
    @board = board
    @client = client
    @counts = { done: 0, total: 0, files: 0, comments: 0, missed: 0 }
  end

  def run
    # Open cards first, as those are the ones someone may be waiting for
    ids = @board.cards.where.not(trello_link: nil).order(Arel.sql('cards.archived_at IS NOT NULL, lists.archived_at IS NOT NULL, cards.id')).pluck(:id)
    @counts[:total] = ids.size
    ids.each do |id|
      card = Card.find_by(id:) and fill(card)
      @counts[:done] += 1
      report('running')
    end
    report('done')
  rescue TrelloClient::Refused
    report('failed', 'Trello no longer accepts that key and token. Make a new token and start again to carry on.')
  rescue TrelloClient::Unavailable
    report('failed', "Trello can't be reached. Start again later to carry on.")
  rescue StandardError
    report('failed', 'Something went wrong. Start again to carry on.')
    raise
  end

  private

  def report(state, error = nil)
    @board.update_columns(trello_download: { state:, error:, at: Time.current, **@counts }.compact)
    BoardChannel.changed(@board) unless state == 'running' # that would be once for every card
  end

  def fill(card)
    source = @client.card(card.trello_link)
    add_comments(card, source['actions'])
    saved = source['attachments'].select { |attachment| attachment['isUpload'] && add_file(card, source['id'], attachment) }
    tidy(card, saved)
  rescue TrelloClient::Missing
    @counts[:missed] += 1
  end

  def add_comments(card, actions)
    known = card.comments.pluck(:created_at).to_set
    actions.each do |action|
      comment = Comment.from_trello(action, @board.user)
      next if comment.body.blank? || known.include?(comment.created_at)

      card.comments << comment
      @counts[:comments] += 1
    end
  end

  # True once the file is on the card
  def add_file(card, source_id, attachment)
    return true if card.files.blobs.any? { |blob| blob.metadata['trello_id'] == attachment['id'] }

    name = attachment['fileName'].presence || attachment['name']
    @client.download(source_id, attachment['id'], name) do |io|
      card.files.attach(io:, filename: attachment['name'].presence || name, content_type: attachment['mimeType'].presence,
                        metadata: { trello_id: attachment['id'] })
    end
    @counts[:files] += 1
    report('running')
    true
  rescue TrelloClient::Missing
    @counts[:missed] += 1
    false
  end

  # Takes out the notes the import left about what is now here
  def tidy(card, saved)
    card.with_lock do
      before, heading, notes = card.description.rpartition(/^From Trello\n/)
      next if heading.empty?

      lines = notes.lines.reject { |line| line.match?(/\AComments: \d+ of \d+ were in the export$/) || saved.any? { |a| line.include?("/attachments/#{a['id']}/") } }
      lines.pop if lines.last&.strip == 'Attachments:'
      card.update!(description: "#{before}#{heading}#{lines.join}".rstrip)
    end
  end
end
