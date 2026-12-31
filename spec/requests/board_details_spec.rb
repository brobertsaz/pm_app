# The smaller things people do to a board, each by someone on it
RSpec.describe 'Board details' do
  let(:user) { User.create!(email: 'a@example.com', password: 'password', name: 'Ann') }
  let(:board) { user.owned_boards.create!(name: 'Shop') }
  let(:todo) { board.lists.find_by!(name: 'To do') }
  let(:doing) { board.lists.find_by!(name: 'Doing') }

  before do
    sign_in user
    get '/boards'
  end

  def json(verb, path, params = nil)
    public_send(verb, path, params:, as: :json)
    response.parsed_body if response.media_type == 'application/json'
  end

  it 'puts an archived list and card back' do
    card = todo.add_card!(title: 'One')
    todo.add_card!(title: 'Two')
    post "/lists/#{doing.id}/archive"
    post "/cards/#{card.id}/archive"
    expect(json(:get, "/boards/#{board.id}/archive")).to match('lists' => [include('name' => 'Doing', 'cards' => 0)], 'cards' => [include('title' => 'One')])

    post "/lists/#{doing.id}/restore"
    post "/cards/#{card.id}/restore"
    expect(board.lists.active.order(:position).pluck(:name, :position)).to eq [['To do', 0], ['Done', 1], ['Doing', 2]]
    expect(todo.cards.active.order(:position).pluck(:title, :position)).to eq [['Two', 0], ['One', 1]]
  end

  it 'archives only the chosen cards, and only from that list' do
    one, two = %w[One Two].map { |title| todo.add_card!(title:) }
    elsewhere = doing.add_card!(title: 'Three')
    json(:post, "/lists/#{todo.id}/archive_cards", card_ids: [one.id, elsewhere.id])
    expect(board.cards.archived.pluck(:title)).to eq ['One']
    expect(two.reload.position).to eq 0
  end

  it 'renames, moves, folds and marks a list' do
    json(:patch, "/lists/#{doing.id}", list: { name: 'Now', position: 0, collapsed: true })
    expect(board.lists.active.order(:position).pluck(:name)).to eq ['Now', 'To do', 'Done']
    expect(doing.reload).to be_collapsed
    json(:patch, "/lists/#{doing.id}", list: { done: true })
    expect(board.lists.where(done: true).pluck(:name)).to eq ['Now']
    expect(json(:patch, "/lists/#{doing.id}", list: { name: ' ' })['error']).to include 'Name'
  end

  it 'ticks, dates and removes a checklist step' do
    card = todo.add_card!(title: 'One')
    step = json(:post, "/cards/#{card.id}/checklist_items", checklist_item: { title: 'Cut' })
    json(:patch, "/checklist_items/#{step['id']}", checklist_item: { done: true, due_on: '2026-05-01' })
    expect(json(:get, "/cards/#{card.id}")).to include('checked' => 1, 'checklist_items' => [include('title' => 'Cut', 'done' => true, 'due_on' => '2026-05-01')])
    delete "/checklist_items/#{step['id']}"
    expect(card.checklist_items).to be_empty
  end

  it 'makes a card wait for another, and stop waiting' do
    card, blocker = %w[One Two].map { |title| todo.add_card!(title:) }
    expect(json(:post, "/cards/#{card.id}/blocks", blocker_id: blocker.id)['blocker_ids']).to eq [blocker.id]
    expect(json(:delete, "/cards/#{card.id}/blocks/#{blocker.id}")['blocker_ids']).to eq []
  end

  it 'opens and closes the invite link' do
    link = json(:post, "/boards/#{board.id}/invite")
    expect(json(:get, "/boards/#{board.id}")['invite']['url']).to eq link['url']
    delete "/boards/#{board.id}/invite"
    expect(json(:get, "/boards/#{board.id}")['invite']).to be_nil
    expect(Board.invited_by(link['url'][%r{[^/]+\z}])).to be_nil
  end

  it 'turns away a file that is too big, and shows a picture in the page' do
    card = todo.add_card!(title: 'One')
    file = -> { Rack::Test::UploadedFile.new(StringIO.new('picture'), 'image/png', original_filename: 'a.png') }
    stub_const('Card::MAX_FILE_SIZE', 3)
    post "/cards/#{card.id}/files", params: { file: file.call }
    expect(response).to have_http_status(:unprocessable_content)
    stub_const('Card::MAX_FILE_SIZE', 30)
    post "/cards/#{card.id}/files", params: { file: file.call }
    id = response.parsed_body['id']
    get "/files/#{id}", params: { inline: 1 }
    follow_redirect!
    expect(response.headers['Content-Disposition']).to start_with 'inline'
    get "/files/#{id}"
    follow_redirect!
    expect(response.headers['Content-Disposition']).to start_with 'attachment'
  end

  it 'opens a card straight from a link, and ignores a link to someone else’s' do
    card = todo.add_card!(title: 'One', description: 'Oak')
    theirs = User.create!(email: 'b@example.com', password: 'password').owned_boards.create!(name: 'Private').lists.first.add_card!(title: 'z')
    linked = ->(id) {
      get("/boards/#{board.id}", params: { card: id })
      JSON.parse(response.parsed_body.at('[data-vue]')['data-props'])['linked']
    }
    expect(linked.call(card.id)).to include('title' => 'One', 'description' => 'Oak')
    expect(linked.call(theirs.id)).to be_nil
  end

  it 'keeps formulas out of the exported spreadsheet' do
    todo.add_card!(title: '=SUM(A1)', description: 'He said "no"')
    get "/boards/#{board.id}/export"
    csv = Zip::File.open_buffer(StringIO.new(response.body)).read('cards.csv').force_encoding('UTF-8')
    expect(csv).to include %("'=SUM(A1)"), '"He said ""no"""'
  end

  it 'refuses an import without a file, or one that is too big' do
    post '/trello_imports', params: { file: 'text' }
    expect(response.parsed_body['error']).to eq 'Choose a Trello export file'
    stub_const('TrelloImport::MAX_FILE_SIZE', 1)
    post '/trello_imports', params: { file: Rack::Test::UploadedFile.new(StringIO.new('{}'), 'application/json', original_filename: 'b.json') }
    expect(response.parsed_body['error']).to include '100 MB'
  end

  it 'deletes an archived list for good, with its cards' do
    todo.add_card!(title: 'One')
    delete "/lists/#{todo.id}"
    expect(response).to have_http_status(:not_found)
    post "/lists/#{todo.id}/archive"
    delete "/lists/#{todo.id}"
    expect(Card.count).to eq 0
  end
end
