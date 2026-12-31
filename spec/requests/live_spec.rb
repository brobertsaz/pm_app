RSpec.describe 'Telling others a board changed' do
  let(:owner) { User.create!(email: 'owner@example.com', password: 'password', name: 'Olive') }
  let(:member) { User.create!(email: 'member@example.com', password: 'password', name: 'Max') }
  let(:board) { owner.owned_boards.create!(name: 'Kitchen') }
  let(:list) { board.lists.order(:position).first }
  let(:card) { list.add_card!(title: 'Order cabinets') }
  let(:other) { list.add_card!(title: 'Measure') }
  let(:label) { board.labels.create!(name: 'Paint', color: 'teal') }

  before do
    board.add_person!(member)
    card
    sign_in owner
    get '/boards'
  end

  def tell = have_broadcasted_to(board).from_channel(BoardChannel)

  def change(verb, path, params = {})
    expect { public_send(verb, path, params:, headers: { 'X-Tab' => 'abc' }, as: :json) }.to tell.with(tab: 'abc').once, "#{verb} #{path}"
    expect(response).to have_http_status(:success), "#{verb} #{path}"
  end

  it 'happens for every kind of change' do
    item = card.checklist_items.create!(title: 'Doors')
    comment = card.comments.create!(user: owner, body: 'Hi')
    card.files.attach(io: StringIO.new('x'), filename: 'x.txt')

    change :patch, "/boards/#{board.id}", board: { name: 'Bath' }
    change :post, "/boards/#{board.id}/lists", list: { name: 'Later' }
    change :patch, "/lists/#{list.id}", list: { name: 'Soon' }
    change :post, "/lists/#{list.id}/arrange", card_ids: [other.id, card.id]
    change :post, "/lists/#{list.id}/cards", card: { title: 'New' }
    change :patch, "/cards/#{card.id}", card: { title: 'Order doors' }
    change :post, "/cards/#{card.id}/move", list_id: board.lists.second.id, position: 0
    change :post, "/cards/#{card.id}/checklist_items", checklist_item: { title: 'Hinges' }
    change :patch, "/checklist_items/#{item.id}", checklist_item: { done: true }
    change :delete, "/checklist_items/#{item.id}"
    change :post, "/cards/#{card.id}/comments", comment: { body: 'Hello' }
    change :delete, "/comments/#{comment.id}"
    change :delete, "/files/#{card.files.first.id}"
    change :post, "/cards/#{card.id}/blocks", blocker_id: other.id
    change :post, "/boards/#{board.id}/labels", label: { name: 'Wood', color: 'rose' }
    change :patch, "/labels/#{label.id}", label: { name: 'Oak' }
    change :delete, "/labels/#{label.id}"
    change :post, "/cards/#{card.id}/archive"
    change :patch, '/profile', user: { name: 'Liv' }
    change :delete, "/boards/#{board.id}/people/#{member.id}"
    change :delete, "/boards/#{board.id}"
  end

  it 'stays quiet for looking and for what was refused' do
    expect { get "/boards/#{board.id}.json" }.not_to tell
    expect { patch "/cards/#{card.id}", params: { card: { title: '' } }, as: :json }.not_to tell
    expect(response).to have_http_status(:unprocessable_content)
  end

  it 'cuts the connection of someone who is removed' do
    expect { delete "/boards/#{board.id}/people/#{member.id}" }
      .to have_broadcasted_to("action_cable/#{member.to_gid_param}").with(type: 'disconnect', reconnect: true)
  end
end
