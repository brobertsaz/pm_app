RSpec.describe 'Boards' do
  let(:user) { User.create!(email: 'a@example.com', password: 'password') }
  let(:board) { user.owned_boards.create!(name: 'Kitchen') }
  let(:list) { board.lists.order(:position).first }
  let(:card) { list.add_card!(title: 'Order cabinets', due_on: '2026-01-02') }

  # The test sign-in only sticks once a request has succeeded, so load a page before anything that may 404
  def sign_in_as(someone)
    sign_in someone
    get '/boards'
  end

  before { sign_in_as user }

  it 'shows every page, with and without boards' do
    ['/', '/boards', '/search', '/search?q=cab'].each do |path|
      get path
      expect(response).to have_http_status(:ok), path
    end
    card
    ['/', '/boards', "/boards/#{board.id}", '/search?q=cab'].each do |path|
      get path
      expect(response).to have_http_status(:ok), path
    end
    expect(response.body).to include 'Order cabinets'
  end

  it 'sends signed-out visitors to sign in' do
    sign_out user
    get '/boards'
    expect(response).to redirect_to '/users/sign_in'
  end

  it 'creates a board and a card' do
    post '/boards', params: { board: { name: 'Trip', color: 'blue' } }, as: :json
    list = Board.find(response.parsed_body['id']).lists.first
    post "/lists/#{list.id}/cards", params: { card: { title: 'Book flights', due_on: '2026-01-02' } }, as: :json
    expect(response.parsed_body).to include('title' => 'Book flights', 'due_on' => '2026-01-02', 'position' => 0)
  end

  it 'explains a rejected change' do
    patch "/cards/#{card.id}", params: { card: { title: '' } }, as: :json
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body['error']).to eq "Title can't be blank"
  end

  it 'edits everything on a card' do
    label = board.labels.create!(name: 'Shopping', color: 'yellow')
    patch "/cards/#{card.id}", params: { card: { description: 'Oak', due_on: nil, label_ids: [label.id] } }, as: :json
    post "/cards/#{card.id}/checklist_items", params: { checklist_item: { title: 'Measure' } }, as: :json
    patch "/checklist_items/#{response.parsed_body['id']}", params: { checklist_item: { done: true } }, as: :json
    post "/cards/#{card.id}/comments", params: { comment: { body: 'Called them' } }, as: :json

    get "/cards/#{card.id}"
    expect(response.parsed_body).to include('description' => 'Oak', 'due_on' => nil, 'label_ids' => [label.id], 'checked' => 1, 'comments' => 1)
  end

  it 'attaches, downloads and deletes a file' do
    file = Rack::Test::UploadedFile.new(StringIO.new('hello'), 'text/plain', original_filename: 'note.txt')
    post "/cards/#{card.id}/files", params: { file: }
    id = response.parsed_body['id']
    get "/files/#{id}"
    follow_redirect!
    expect(response.body).to eq 'hello'
    delete "/files/#{id}"
    expect(card.reload.files).to be_empty
  end

  it 'takes no files through the route Rails adds for them' do
    [true, false].each do |signed_in|
      sign_out :user unless signed_in
      post '/rails/active_storage/direct_uploads', params: { blob: { filename: 'a.txt', byte_size: 1, checksum: 'x', content_type: 'text/plain' } }, as: :json
      expect(response).to have_http_status(:not_found)
    end
    expect(ActiveStorage::Blob.count).to eq 0
  end

  it 'only deletes for good what is already archived' do
    delete "/cards/#{card.id}"
    expect(response).to have_http_status(:not_found)
    post "/cards/#{card.id}/archive"
    delete "/cards/#{card.id}"
    expect(Card.exists?(card.id)).to be false
  end

  it 'will not move a card to another board' do
    other = user.owned_boards.create!(name: 'Other').lists.first
    post "/cards/#{card.id}/move", params: { list_id: other.id, position: 0 }, as: :json
    expect(response).to have_http_status(:not_found)
  end

  it 'ignores labels from another board' do
    foreign = user.owned_boards.create!(name: 'Other').labels.create!(name: 'X', color: 'rose')
    patch "/cards/#{card.id}", params: { card: { label_ids: [foreign.id] } }, as: :json
    expect(card.reload.labels).to be_empty
  end

  describe "another user's board" do
    let(:label) { board.labels.create!(name: 'Mine', color: 'rose') }
    let(:item) { card.checklist_items.create!(title: 'Mine') }
    let(:comment) { card.comments.create!(user:, body: 'Mine') }
    let(:attachment) { card.files.attach(io: StringIO.new('x'), filename: 'x.txt') && card.files.first }

    it 'is out of reach by every route' do
      requests = [
        [:get, "/boards/#{board.id}"], [:patch, "/boards/#{board.id}"], [:delete, "/boards/#{board.id}"], [:get, "/boards/#{board.id}/archive"],
        [:post, "/boards/#{board.id}/lists"], [:post, "/boards/#{board.id}/labels"],
        [:patch, "/lists/#{list.id}"], [:delete, "/lists/#{list.id}"], [:post, "/lists/#{list.id}/archive"], [:post, "/lists/#{list.id}/restore"],
        [:post, "/lists/#{list.id}/cards"],
        [:get, "/cards/#{card.id}"], [:patch, "/cards/#{card.id}"], [:delete, "/cards/#{card.id}"], [:post, "/cards/#{card.id}/move"],
        [:post, "/cards/#{card.id}/archive"], [:post, "/cards/#{card.id}/restore"],
        [:post, "/cards/#{card.id}/checklist_items"], [:post, "/cards/#{card.id}/comments"], [:post, "/cards/#{card.id}/files"],
        [:patch, "/labels/#{label.id}"], [:delete, "/labels/#{label.id}"],
        [:patch, "/checklist_items/#{item.id}"], [:delete, "/checklist_items/#{item.id}"],
        [:delete, "/comments/#{comment.id}"], [:get, "/files/#{attachment.id}"], [:delete, "/files/#{attachment.id}"]
      ]
      sign_out user
      sign_in_as User.create!(email: 'b@example.com', password: 'password')

      body = { board: { name: 'x' }, list: { name: 'x' }, card: { title: 'x', label_ids: [] }, label: { name: 'x' }, checklist_item: { title: 'x' }, comment: { body: 'x' } }
      requests.each do |verb, path|
        verb == :get ? get(path) : public_send(verb, path, params: body, as: :json)
        expect(response).to have_http_status(:not_found), "#{verb} #{path} gave #{response.status}"
      end
    end
  end
end
