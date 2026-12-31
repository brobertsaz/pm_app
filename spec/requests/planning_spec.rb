require 'rails_helper'
require 'zip'

RSpec.describe 'Planning' do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { User.create!(email: 'a@example.com', password: 'password') }
  let(:board) { user.owned_boards.create!(name: 'Shop') }
  let(:todo) { board.lists.find_by!(name: 'To do') }
  let(:doing) { board.lists.find_by!(name: 'Doing') }
  let(:done) { board.lists.find_by!(name: 'Done') }

  before do
    sign_in user
    get '/boards'
  end

  def titles(list) = list.cards.active.order(:position).pluck(:title, :position)
  def move(card, list) = post("/cards/#{card.id}/move", params: { list_id: list.id, position: 0 }, as: :json)

  describe 'repeating cards' do
    def due_after(day, repeats, today:)
      travel_to(Time.zone.parse("#{today} 12:00")) { Card.new(due_on: day, repeats:).next_due.to_s }
    end

    it 'works out the next date' do
      expect(due_after('2026-01-02', 'weekdays', today: '2026-01-02')).to eq '2026-01-05' # Friday to Monday
      expect(due_after('2026-01-05', 'weekly', today: '2026-01-20')).to eq '2026-01-26' # skips the weeks missed
      expect(due_after('2026-01-30', 'daily', today: '2026-01-02')).to eq '2026-01-31' # finished early
      expect(due_after('2026-01-31', 'monthly', today: '2026-03-01')).to eq '2026-03-31'
    end

    it 'adds the next one when finished, and takes it back when that is undone' do
      card = todo.add_card!(title: 'Order stock', due_on: '2026-01-05', repeats: 'weekly')
      card.checklist_items.create!(title: 'Count', done: true, due_on: '2026-01-04')

      travel_to(Time.zone.parse('2026-01-05 12:00')) { move(card, done) }
      following = todo.cards.active.sole
      expect(response.parsed_body['added']).to include('id' => following.id, 'due_on' => '2026-01-12', 'repeats' => 'weekly')
      expect(following.checklist_items.pluck(:title, :done, :due_on)).to eq [['Count', false, Date.new(2026, 1, 11)]]

      move(card, todo)
      expect(response.parsed_body['removed']).to eq following.id
      expect(todo.cards.active.pluck(:id, :repeats)).to eq [[card.id, 'weekly']]
    end

    it 'keeps the next one if it has been worked on' do
      card = todo.add_card!(title: 'Order stock', due_on: '2026-01-05', repeats: 'weekly')
      move(card, done)
      todo.cards.active.sole.comments.create!(user:, body: 'Started')
      move(card, todo)
      expect(todo.cards.active.count).to eq 2
    end

    it "goes by the reader's day, not the server's" do
      cookies[:time_zone] = 'America/Chicago'
      card = todo.add_card!(title: 'Close up', due_on: '2026-01-05', repeats: 'daily')
      travel_to(Time.utc(2026, 1, 6, 3)) { move(card, done) } # still the evening of the 5th in Chicago
      expect(response.parsed_body['added']['due_on']).to eq '2026-01-06'
    end
  end

  describe 'waiting on other cards' do
    let(:first) { todo.add_card!(title: 'Measure') }
    let(:second) { todo.add_card!(title: 'Cut', due_on: Date.current) }

    it 'refuses loops and cards from elsewhere' do
      post "/cards/#{second.id}/blocks", params: { blocker_id: first.id }, as: :json
      expect(response.parsed_body['blockers']).to eq [{ 'id' => first.id, 'title' => 'Measure' }]
      expect(CardBlock.unfinished.count).to eq 1
      post "/cards/#{first.id}/blocks", params: { blocker_id: second.id }, as: :json
      expect(response).to have_http_status(:unprocessable_content)
      other = user.owned_boards.create!(name: 'Other').lists.first.add_card!(title: 'x')
      post "/cards/#{first.id}/blocks", params: { blocker_id: other.id }, as: :json
      expect(response).to have_http_status(:not_found)
      move(first, done)
      expect(CardBlock.unfinished.count).to eq 0
    end
  end

  it 'finds words anywhere on a card, in the archive too' do
    card = todo.add_card!(title: 'Fix sign')
    card.comments.create!(user:, body: 'Ask about the walnut frame')
    card.files.attach(io: StringIO.new('x'), filename: 'invoice.png')
    card.archive!
    todo.add_card!(title: 'Something else')
    get '/search', params: { q: 'walnut sign' }
    expect(response.body).to include('Fix sign', 'archived', 'walnut frame')
    get '/search', params: { q: 'invoice' }
    expect(response.body).to include('Fix sign')
    get '/search', params: { q: 'walnut else' }
    expect(response.body).to include('No cards found')
    get "/boards/#{board.id}", params: { card: card.id }
    expect(response).to have_http_status(:ok)
  end

  it 'arranges cards within, between and back from the archive' do
    a, b, c = %w[a b c].map { |title| todo.add_card!(title:) }
    post "/lists/#{todo.id}/arrange", params: { card_ids: [c.id, a.id, b.id] }, as: :json
    expect(titles(todo)).to eq [['c', 0], ['a', 1], ['b', 2]]
    post "/lists/#{doing.id}/arrange", params: { card_ids: [c.id, b.id] }, as: :json
    expect([titles(todo), titles(doing)]).to eq [[['a', 0]], [['c', 0], ['b', 1]]]
    post "/lists/#{doing.id}/archive_cards", params: { card_ids: [c.id, a.id] }, as: :json # a isn't on this list
    expect([titles(todo), titles(doing)]).to eq [[['a', 0]], [['b', 0]]]
    post "/lists/#{doing.id}/arrange", params: { card_ids: [c.id, b.id] }, as: :json
    expect(titles(doing)).to eq [['c', 0], ['b', 1]]
    stranger = User.create!(email: 'b@example.com', password: 'password').owned_boards.create!(name: 'Private').lists.first.add_card!(title: 'z')
    post "/lists/#{doing.id}/arrange", params: { card_ids: [stranger.id] }, as: :json
    expect(stranger.reload.list.board.name).to eq 'Private'
  end

  it 'shows dated steps in Today and the calendar' do
    card = todo.add_card!(title: 'Open shop', due_on: '2026-02-10')
    card.checklist_items.create!(title: 'Paint door', due_on: '2026-02-03')
    get '/'
    expect(response.body).to include 'Paint door'
    get '/calendar', params: { month: '2026-02' }
    expect(response.body).to include('Open shop', 'Paint door')
    get '/calendar', params: { month: '2026-13' }
    expect(response).to have_http_status(:ok)
    move(card, done)
    get '/'
    expect(response.body).not_to include 'Paint door'
  end

  it 'gives each list its own colour, which can be changed' do
    expect(board.lists.order(:position).pluck(:color)).to eq %w[blue violet green]
    patch "/lists/#{todo.id}", params: { list: { color: 'rose' } }, as: :json
    expect(todo.reload.color).to eq 'rose'
    patch "/lists/#{todo.id}", params: { list: { color: 'url(x)' } }, as: :json
    expect(response).to have_http_status(:unprocessable_content)
  end

  it 'exports everything, files included' do
    card = todo.add_card!(title: '=SUM(A1)', due_on: '2026-02-10')
    card.comments.create!(user:, body: 'Said "yes"')
    card.files.attach(io: StringIO.new('picture'), filename: 'a.png')
    card.archive!
    get "/boards/#{board.id}/export"
    zip = {}
    Zip::File.open_buffer(StringIO.new(response.body)) { |z| z.each { |entry| zip[entry.name] = entry.get_input_stream.read } }
    expect(JSON.parse(zip['board.json'])['cards'].sole).to include('title' => '=SUM(A1)', 'comments' => [include('body' => 'Said "yes"')])
    expect(zip['cards.csv'].force_encoding('UTF-8')).to include(%("'=SUM(A1)"), 'Said ""yes""')
    expect(zip["files/#{card.id}/#{card.files.first.id}-a.png"]).to eq 'picture'
  end
end
