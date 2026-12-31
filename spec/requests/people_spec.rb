RSpec.describe 'Sharing a board' do
  let(:owner) { User.create!(email: 'owner@example.com', password: 'password', name: 'Olive') }
  let(:member) { User.create!(email: 'member@example.com', password: 'password', name: 'Max') }
  let(:board) { owner.owned_boards.create!(name: 'Kitchen') }
  let(:card) { board.lists.order(:position).first.add_card!(title: 'Order cabinets', due_on: Date.current) }
  let(:token) do
    board.open_invite!
    board.invite_token
  end

  before { Rails.cache.clear }

  # The test sign-in only sticks once a request has succeeded
  def sign_in_as(someone)
    sign_in someone
    get '/boards'
  end

  def update_card(changes) = patch("/cards/#{card.id}", params: { card: changes }, as: :json)

  describe 'an invite link' do
    it 'lets someone make an account and join, though sign-up is closed' do
      get "/invites/#{token}"
      expect(response.body).to include 'Olive invited you'
      post "/invites/#{token}", params: { user: { name: ' New  Person ', email: 'new@example.com', password: 'password' } }
      expect(response).to redirect_to "/boards/#{board.id}"
      expect(board.reload.people.map(&:name)).to contain_exactly 'Olive', 'New Person'
      follow_redirect!
      expect(response).to have_http_status(:ok)
    end

    it 'makes no account when something is missing or taken' do
      member
      post "/invites/#{token}", params: { user: { name: '', email: 'new@example.com', password: 'password' } }
      expect(response).to have_http_status(:unprocessable_content)
      post "/invites/#{token}", params: { user: { name: 'Max', email: member.email, password: 'password' } }
      expect(response).to have_http_status(:unprocessable_content)
      expect([User.count, board.memberships.count]).to eq [2, 1]
    end

    it 'comes back to the invite after signing in, and joins once' do
      member
      get "/invites/#{token}"
      post '/users/sign_in', params: { user: { email: member.email, password: 'password' } }
      expect(response).to redirect_to "/invites/#{token}"
      2.times { post "/invites/#{token}" }
      expect(board.people).to contain_exactly owner, member
      get "/invites/#{token}"
      expect(response).to redirect_to "/boards/#{board.id}"
    end

    it 'stops working when it is closed, replaced or out of date' do
      old = token
      board.open_invite!
      travel_to(8.days.from_now) { get "/invites/#{board.invite_token}" }
      expect(response).to have_http_status(:not_found)
      [old, board.invite_token].each do |each_token|
        board.close_invite! if each_token != old
        post "/invites/#{each_token}", params: { user: { name: 'X', email: 'x@example.com', password: 'password' } }
        expect(response).to have_http_status(:not_found)
      end
      expect(User.exists?(email: 'x@example.com')).to be false
    end
  end

  describe 'someone on the board' do
    before do
      board.add_person!(member)
      card
      sign_in_as member
    end

    it 'can use it everywhere' do
      ['/', '/boards', "/boards/#{board.id}", '/calendar', '/search?q=cabinets'].each do |path|
        get path
        expect(response.body).to include(path == '/boards' ? 'Kitchen' : 'Order cabinets'), path
      end
      update_card(title: 'Order doors')
      expect(card.reload.title).to eq 'Order doors'
    end

    it 'never sees the invite link and cannot change who is on the board, or delete it' do
      token
      get "/boards/#{board.id}.json"
      expect(response.parsed_body).to include('invite' => nil, 'me' => member.id, 'owner_id' => owner.id)
      expect(response.body).not_to include board.invite_token
      expect(response.body).not_to include '@example.com'
      post "/boards/#{board.id}/invite"
      expect(response).to have_http_status(:not_found)
      delete "/boards/#{board.id}/people/#{owner.id}"
      expect(response).to have_http_status(:not_found)
      delete "/boards/#{board.id}"
      expect(response).to have_http_status(:not_found)
      expect(board.reload.people).to include owner
    end

    it 'cannot delete what someone else wrote' do
      comment = card.comments.create!(user: owner, body: 'Hi')
      delete "/comments/#{comment.id}"
      expect(response).to have_http_status(:not_found)
    end

    it 'can leave, which takes them off its cards and shuts them out' do
      card.people << member
      delete "/boards/#{board.id}/people/#{member.id}"
      expect(response).to have_http_status(:no_content)
      expect(card.reload.people).to be_empty
      get "/cards/#{card.id}"
      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'the owner' do
    before { sign_in_as owner }

    it 'can remove someone, which closes the link they came by' do
      board.add_person!(member)
      card.people = [owner, member]
      old = token
      delete "/boards/#{board.id}/people/#{member.id}"
      expect(board.reload.people).to eq [owner]
      expect(card.reload.people).to eq [owner]
      expect(Board.invited_by(old)).to be_nil
    end

    it 'cannot leave their own board' do
      delete "/boards/#{board.id}/people/#{owner.id}"
      expect(response).to have_http_status(:not_found)
    end

    it 'puts only people on the board on a card' do
      update_card(person_ids: [owner.id, member.id])
      expect(response.parsed_body['person_ids']).to eq [owner.id]
      board.add_person!(member)
      update_card(person_ids: [owner.id, member.id])
      expect(response.parsed_body['person_ids']).to contain_exactly owner.id, member.id
      update_card(person_ids: [])
      expect(card.reload.people).to be_empty
    end

    it 'keeps people on the next one of a repeating card' do
      card.update!(repeats: 'weekly', people: [owner])
      post "/cards/#{card.id}/move", params: { list_id: board.done_list.id, position: 0 }, as: :json
      expect(response.parsed_body.dig('added', 'person_ids')).to eq [owner.id]
    end

    it 'sees on Today which cards are theirs' do
      mine = -> {
        get '/'
        JSON.parse(response.parsed_body.at('[data-vue]')['data-props'])['cards'].sole['mine']
      }
      card
      expect(mine.call).to be true
      board.add_person!(member)
      expect(mine.call).to be false
      card.people << owner
      expect(mine.call).to be true
    end

    it 'can change their name but not remove it' do
      patch '/profile', params: { user: { name: 'Liv' } }, as: :json
      patch '/profile', params: { user: { name: ' ' } }, as: :json
      expect(response).to have_http_status(:unprocessable_content)
      expect(owner.reload.display_name).to eq 'Liv'
    end
  end

  describe 'the invite link, opened by the owner' do
    it 'says who it is for instead of looking like someone joined' do
      sign_in_as owner
      get "/invites/#{token}"
      expect(response.body).to include('Send the link to someone else', "/boards/#{board.id}")
      expect(board.people).to contain_exactly owner
    end
  end

  describe 'whoever runs the server' do
    let(:garden) { member.owned_boards.create!(name: 'Garden') }

    before do
      owner # the first account, so it runs the server
      garden
      card.people << member
      board.add_person!(member)
    end

    it 'sees everyone and their boards, and can take someone off all but their own' do
      old_token = token
      sign_in_as owner
      get '/settings'
      expect(response.body).to include(member.email, 'On Kitchen', 'Owns Garden')
      delete "/settings/people/#{member.id}"
      expect(response).to redirect_to '/settings#people'
      expect(member.reload.boards).to contain_exactly garden
      expect(card.reload.people).to be_empty
      expect(Board.invited_by(old_token)).to be_nil
    end

    it 'cannot remove themselves, and nobody else can remove anyone' do
      sign_in_as owner
      delete "/settings/people/#{owner.id}"
      expect(response).to have_http_status(:not_found)
      sign_in_as member
      delete "/settings/people/#{owner.id}"
      expect(response).to have_http_status(:not_found)
      expect(board.people).to contain_exactly owner, member
    end
  end
end
