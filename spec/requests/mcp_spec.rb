RSpec.describe 'AI tools' do
  let(:owner) { User.create!(email: 'owner@example.com', password: 'password', name: 'Olive') }
  let(:stranger) { User.create!(email: 'stranger@example.com', password: 'password', name: 'Sam') }
  let(:board) { owner.owned_boards.create!(name: 'Kitchen') }
  let(:todo) { board.lists.order(:position).first }
  let(:card) { todo.add_card!(title: 'Order cabinets', description: 'Oak ones', due_on: Date.new(2027, 1, 5)) }
  let(:token) { owner.access_tokens.create!(name: 'Laptop') }

  def rpc(method, params = {}, secret: token.secret, **headers)
    post '/mcp', params: { jsonrpc: '2.0', id: 1, method:, params: }.to_json,
                 headers: { 'Content-Type' => 'application/json', 'Accept' => 'application/json, text/event-stream', 'Authorization' => "Bearer #{secret}", **headers }
    response.parsed_body
  end

  def result_of(name, arguments = {}, **) = rpc('tools/call', { name:, arguments: }, **)['result']

  def ask(...) = JSON.parse(result_of(...).dig('content', 0, 'text'))

  describe 'a token' do
    it 'is shown once, kept only as a hash, and stops working when removed' do
      sign_in owner
      post '/access_tokens', params: { access_token: { name: ' My  laptop ' } }
      expect(response).to have_http_status(:created)
      expect(response.headers['Cache-Control']).to include 'no-store'
      secret = response.body[/wobble_[\w-]{43}/]
      made = owner.access_tokens.sole
      expect(made.name).to eq 'My laptop'
      expect(made.attributes.values.map(&:to_s)).not_to include(a_string_including(secret))
      get '/account'
      expect(response.body).to include('My laptop', 'Not used yet')
      expect(response.body).not_to include secret

      sign_out owner
      expect(rpc('tools/list', secret:)['result']['tools'].size).to eq 6
      expect(made.reload.last_used_at).to be_present

      sign_in owner
      delete "/access_tokens/#{made.id}"
      expect(response).to redirect_to '/account'
      rpc('tools/list', secret:)
      expect(response).to have_http_status(:unauthorized)
    end

    it 'needs a name' do
      sign_in owner
      post '/access_tokens', params: { access_token: { name: ' ' } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(AccessToken.count).to eq 0
    end

    it 'stops working when the password changes, and not for other changes' do
      token
      owner.update!(name: 'Olivia')
      rpc('tools/list')
      expect(response).to have_http_status(:ok)

      put '/users/password', params: { user: { reset_password_token: owner.send(:set_reset_password_token), password: 'something new', password_confirmation: 'something new' } }
      expect(owner.reload.valid_password?('something new')).to be true
      rpc('tools/list')
      expect(response).to have_http_status(:unauthorized)
    end

    it 'can only be removed by its owner' do
      token
      sign_in stranger
      delete "/access_tokens/#{token.id}"
      expect(response).to have_http_status(:not_found)
      expect(AccessToken.exists?(token.id)).to be true
    end
  end

  describe 'connecting' do
    it 'turns away a wrong token, no token, and a browser that is only signed in' do
      rpc('tools/list', secret: 'wobble_wrong')
      expect(response).to have_http_status(:unauthorized)
      sign_in owner
      get '/boards'
      post '/mcp', params: '{}', headers: { 'Content-Type' => 'application/json' }
      expect(response).to have_http_status(:unauthorized)
      expect(response.headers['WWW-Authenticate']).to eq 'Bearer'
    end

    it 'answers on any address, and has no stream to open' do
      host! 'wobble.example.com'
      hello = rpc('initialize', { protocolVersion: '2025-06-18', capabilities: {}, clientInfo: { name: 'test', version: '1' } })
      expect(hello['result']['serverInfo']['name']).to eq 'wobble'
      get '/mcp', headers: { 'Authorization' => "Bearer #{token.secret}", 'Accept' => 'text/event-stream' }
      expect(response).to have_http_status(:method_not_allowed)
    end
  end

  describe 'reading' do
    before { card }

    it 'lists boards with their unfinished cards' do
      board.done_list.add_card!(title: 'Measure')
      expect(ask('list_boards')).to eq [{ 'id' => board.id, 'name' => 'Kitchen', 'unfinished_cards' => 1, 'url' => "http://www.example.com/boards/#{board.id}" }]
    end

    it 'shows a board with names, leaving out what is archived' do
      card.labels << board.labels.create!(name: 'Urgent', color: 'rose')
      card.people << owner
      card.checklist_items.create!(title: 'Measure', done: true)
      todo.add_card!(title: 'Old').archive!
      shown = ask('get_board', { board_id: board.id })
      expect(shown['lists'].pluck('name', 'finished')).to eq [['To do', false], ['Doing', false], ['Done', true]]
      expect(shown['lists'][0]['cards']).to eq [{
        'id' => card.id, 'title' => 'Order cabinets', 'due_on' => '2027-01-05', 'labels' => ['Urgent'], 'people' => ['Olive'],
        'checklist' => '1 of 1 done', 'url' => "http://www.example.com/boards/#{board.id}?card=#{card.id}"
      }]
    end

    it 'cuts long lists short unless asked for one' do
      stub_const('BoardTools::LIMIT', 1)
      todo.add_card!(title: 'Second')
      list = ask('get_board', { board_id: board.id })['lists'][0]
      expect([list['card_count'], list['cards'].size]).to eq [2, 1]
      lists = ask('get_board', { board_id: board.id, list_id: todo.id })['lists']
      expect(lists.sole['cards'].pluck('title')).to eq ['Order cabinets', 'Second']
    end

    it 'searches everything on a card' do
      card.comments.create!(user: owner, body: 'Ask about hinges')
      found = ask('search_cards', { query: 'cabinets HINGES' })
      expect(found.sole).to include('id' => card.id, 'board' => 'Kitchen', 'list' => 'To do', 'finished' => false, 'archived' => false)
      expect(ask('search_cards', { query: 'cabinets taps' })).to eq []
      expect(result_of('search_cards', { query: ' ' })['isError']).to be true
    end

    it 'opens a card' do
      blocker = todo.add_card!(title: 'Pick a colour')
      card.blockers << blocker
      card.checklist_items.create!(title: 'Measure')
      card.comments.create!(user: owner, body: 'Oak or ash?')
      card.files.attach(io: StringIO.new('x'), filename: 'plan.txt')
      expect(ask('get_card', { card_id: card.id })).to include(
        'description' => 'Oak ones', 'list' => 'To do', 'checklist' => [{ 'title' => 'Measure', 'done' => false }], 'files' => ['plan.txt'],
        'waiting_for' => [{ 'id' => blocker.id, 'title' => 'Pick a colour', 'finished' => false }],
        'comments' => [a_hash_including('author' => 'Olive', 'body' => 'Oak or ash?')]
      )
    end

    it 'says how a board is getting on' do
      board.update!(uses_points: true)
      card.update!(points: 5)
      expect(ask('get_progress', { board_id: board.id })).to include('board' => 'Kitchen', 'total' => 5, 'left' => 5, 'finish_on' => nil)
      expect(ask('get_board', { board_id: board.id })['lists'][0]['cards'].sole['points']).to eq 5
    end

    it 'shows what is theirs to do, soonest first' do
      todo.add_card!(title: 'Someday')
      todo.add_card!(title: 'Sooner', due_on: Date.new(2027, 1, 1))
      expect(ask('my_cards')['cards'].pluck('title')).to eq ['Sooner', 'Order cabinets', 'Someday']
      board.add_person!(stranger)
      card.people << owner
      expect(ask('my_cards')).to include('card_count' => 1, 'cards' => [a_hash_including('title' => 'Order cabinets')])
    end

    it 'shows nothing from boards they are not on, or no longer on' do
      secret = stranger.access_tokens.create!(name: 'Theirs').secret
      board.add_person!(stranger)
      expect(result_of('get_card', { card_id: card.id }, secret:)['isError']).to be false
      board.remove_person!(stranger)
      expect(ask('list_boards', secret:)).to eq []
      expect(ask('search_cards', { query: 'cabinets' }, secret:)).to eq []
      expect(ask('my_cards', secret:)['card_count']).to eq 0
      [['get_board', { board_id: board.id }], ['get_progress', { board_id: board.id }], ['get_card', { card_id: card.id }]].each do |name, arguments|
        refused = result_of(name, arguments, secret:)
        expect(refused['isError']).to be true
        expect(refused.to_s).not_to include 'abinets'
      end
    end
  end
end
