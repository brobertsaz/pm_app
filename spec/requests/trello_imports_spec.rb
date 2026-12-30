require 'rails_helper'

RSpec.describe 'Trello imports' do
  let(:user) { User.create!(email: 'a@example.com', password: 'password') }
  let(:export) do
    {
      name: 'Shop',
      labels: [{ id: 'red', name: '', color: 'red_dark' }],
      members: [{ id: 'm1', fullName: 'Sam Lee' }],
      lists: [{ id: 'done', name: 'Done', pos: 2, closed: false }, { id: 'todo', name: 'Next', pos: 1, closed: false },
              { id: 'old', name: 'Done', pos: 0, closed: true }],
      cards: [
        { id: '63e000000000000000000001', name: 'Second', idList: 'todo', pos: 2, desc: 'Oak', idLabels: ['red'], idMembers: ['m1'],
          due: '2026-01-02T03:00:00.000Z', badges: { comments: 3 }, attachments: [{ name: 'plan.pdf', url: 'https://trello.com/plan.pdf' }] },
        { id: 'b', name: 'First', idList: 'todo', pos: 1 },
        { id: 'c', name: 'Gone', idList: 'todo', pos: 0, closed: true, dateClosed: '2025-05-01T12:00:00.000Z' },
        { id: 'd', name: 'Ticked', idList: 'todo', pos: 3, dueComplete: true },
        { id: 'e', name: 'x' * 600, idList: 'old', pos: 1 }
      ],
      checklists: [
        { idCard: 'b', name: 'B', pos: 2, checkItems: [{ name: 'y' * 700, state: 'incomplete', pos: 1 }] },
        { idCard: 'b', name: 'A', pos: 1, checkItems: [{ name: 'two', state: 'incomplete', pos: 2 }, { name: 'one', state: 'complete', pos: 1 }] }
      ],
      actions: [{ type: 'commentCard', date: '2025-06-01T12:00:00.000Z', memberCreator: { fullName: 'Sam Lee' },
                  data: { text: 'Looks good', card: { id: '63e000000000000000000001' } } }]
    }
  end

  def import(content, **params)
    file = Rack::Test::UploadedFile.new(StringIO.new(content), 'application/json', original_filename: 'board.json')
    post '/trello_imports', params: { file:, **params }, headers: { 'Accept' => 'application/json' }
  end

  before do
    sign_in user
    get '/boards'
  end

  it 'brings over lists, cards and what is on them' do
    import(export.to_json, color: 'blue', time_zone: 'America/Chicago')
    expect(response).to have_http_status(:created)
    board = user.boards.find(response.parsed_body['id'])

    expect(board).to have_attributes(name: 'Shop', color: 'blue')
    expect(board.lists.active.order(:position).pluck(:name, :done)).to eq [['Next', false], ['Done', true]]
    expect(board.lists.archived.pluck(:name, :done)).to eq [['Done', false]]
    expect(board.lists.active.order(:position).map { |l| l.cards.active.order(:position).pluck(:title, :position) })
      .to eq [[['First', 0], ['Second', 1]], [['Ticked', 0]]]
    expect(board.cards.archived.pluck(:title)).to eq ['Gone']

    second = board.cards.find_by!(title: 'Second')
    expect(second.due_on).to eq Date.new(2026, 1, 1) # still the evening before in Chicago
    expect(second.created_at.year).to eq 2023
    expect(second.labels.pluck(:name, :color)).to eq [%w[Red rose]]
    expect(second.description).to start_with("Oak\n\nFrom Trello").and include('People: Sam Lee', '1 of 3', 'https://trello.com/plan.pdf')
    expect(second.comments.first.as_props).to include(author: 'Sam Lee', body: 'Looks good')
    expect(board.cards.find_by!(title: 'First').checklist_items.order(:id).pluck(:title, :done))
      .to eq [['A: one', true], ['A: two', false], ["B: #{'y' * 700}", false]]
    expect(board.lists.archived.first.cards.first.description).to include('x' * 600)
  end

  it 'adds a Done list when the board has none' do
    import(export.merge(lists: [{ id: 'todo', name: 'Next', pos: 1 }]).to_json)
    expect(Board.last.lists.order(:position).pluck(:name, :done)).to eq [['Next', false], ['Done', true]]
  end

  it 'turns away anything else and leaves nothing behind' do
    ['not json', '[]', '{"lists": [1], "cards": []}', "\xFF"].each do |content|
      import(content)
      expect(response).to have_http_status(:unprocessable_content), content
      expect(response.parsed_body['error']).to eq "That file isn't a Trello board export"
    end
    expect(Board.count).to eq 0
  end
end
