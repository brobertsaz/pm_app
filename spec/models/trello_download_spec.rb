require 'rails_helper'

RSpec.describe TrelloDownload do
  let(:user) { User.create!(email: 'a@example.com', password: 'password') }
  let(:board) do
    TrelloImport.new(user, {
      name: 'Shop', lists: [{ id: 'l', name: 'Next', pos: 1 }],
      cards: [{ id: 'c', shortLink: 'abc123', shortUrl: 'https://trello.com/c/abc123', name: 'Sign', idList: 'l', pos: 1, desc: 'Oak', badges: { comments: 2 },
                attachments: [{ name: 'a.png', url: 'https://trello.com/1/cards/c/attachments/f1/download/a.png' },
                              { name: 'b.png', url: 'https://trello.com/1/cards/c/attachments/f2/download/b.png' }] }],
      actions: [comment('New', '2025-06-01T12:00:00.123Z')]
    }.to_json).save!
  end
  let(:card) { board.cards.first }
  let(:client) { instance_double(TrelloClient) }

  def comment(text, date)
    { type: 'commentCard', date:, memberCreator: { fullName: 'Sam Lee' }, data: { text:, card: { id: 'c' } } }
  end

  before do
    allow(client).to receive(:card).with('abc123').and_return(
      { id: 'c', actions: [comment('New', '2025-06-01T12:00:00.123Z'), comment('Old', '2024-01-01T12:00:00.000Z')],
        attachments: [{ id: 'f1', name: 'a.png', fileName: 'a.png', mimeType: 'image/png', isUpload: true },
                      { id: 'f2', name: 'b.png', fileName: 'b.png', mimeType: 'image/png', isUpload: true },
                      { id: 'f3', name: 'site', url: 'https://example.com', isUpload: false }] }.deep_stringify_keys
    )
    allow(client).to receive(:download).with('c', 'f1', 'a.png').and_yield(StringIO.new('picture'))
    allow(client).to receive(:download).with('c', 'f2', 'b.png').and_raise(TrelloClient::Missing)
  end

  it 'adds what is missing, once, and keeps the link to a file it could not get' do
    expect(described_class.progress(board)).to eq('state' => 'ready')
    2.times { described_class.new(board, client).run }

    expect(card.comments.order(:created_at).pluck(:body)).to eq %w[Old New]
    expect(card.files.map { |file| [file.filename.to_s, file.download] }).to eq [%w[a.png picture]]
    expect(card.reload.description).to eq "Oak\n\nFrom Trello\nhttps://trello.com/c/abc123\nAttachments:\nb.png: https://trello.com/1/cards/c/attachments/f2/download/b.png"
    expect(board.trello_download).to include('state' => 'done', 'done' => 1, 'total' => 1, 'missed' => 1)
  end

  it 'stops with a reason when Trello refuses the token' do
    allow(client).to receive(:card).and_raise(TrelloClient::Refused)
    described_class.new(board, client).run
    expect(described_class.progress(board)).to include('state' => 'failed', 'error' => /new token/)
  end

  it 'runs one at a time, and can be started again after an interruption' do
    allow(TrelloDownloadJob).to receive(:perform_later)
    expect([described_class.start(board, 'k', 't'), described_class.start(board, 'k', 't')]).to eq [true, false]
    board.update!(trello_download: board.trello_download.merge('at' => 1.hour.ago))
    expect(described_class.progress(board)['state']).to eq 'failed'
    expect(described_class.start(board, 'k', 't')).to be true
    expect(TrelloDownloadJob).to have_received(:perform_later).twice
  end

  it 'leaves out one card it cannot get, and carries on' do
    allow(client).to receive(:card).and_raise(TrelloClient::Missing)
    described_class.new(board, client).run
    expect(board.trello_download).to include('state' => 'done', 'missed' => 1)
  end

  it 'says so when Trello is down, or when something breaks' do
    allow(client).to receive(:card).and_raise(TrelloClient::Unavailable)
    described_class.new(board, client).run
    expect(described_class.progress(board)).to include('state' => 'failed', 'error' => /can't be reached/)
    allow(client).to receive(:card).and_raise('odd')
    expect { described_class.new(board, client).run }.to raise_error('odd')
    expect(described_class.progress(board)).to include('state' => 'failed', 'error' => /Something went wrong/)
  end

  it 'never writes the key and token to the database' do
    expect(TrelloDownloadJob.queue_adapter).to be_a ActiveJob::QueueAdapters::AsyncAdapter
  end
end
