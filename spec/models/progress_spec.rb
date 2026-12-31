RSpec.describe Progress do
  let(:start) { Time.utc(2027, 1, 4, 12) }
  let(:owner) { User.create!(email: 'owner@example.com', password: 'password', name: 'Olive') }
  let(:board) { travel_to(start) { owner.owned_boards.create!(name: 'App', uses_points: true, progress_from: start) } }
  let(:todo) { board.lists.find_by!(name: 'To do') }
  let(:done) { board.lists.find_by!(name: 'Done') }

  def on(day, &) = travel_to(start + day.days, &)
  def add(points, day: 0, title: 'Card', list: todo) = on(day) { list.add_card!(title:, points:) }
  def finish(card, day) = on(day) { Card.find(card.id).move_to(done, 0) }
  def progress(day) = on(day) { described_class.new(Board.find(board.id)).as_props }

  it 'estimates the finish from the recent pace, and shows what added work does to it' do
    cards = Array.new(4) { add(10) }
    on(1) { board.update!(target_on: Date.new(2027, 2, 1)) }
    finish(cards[0], 7)
    finish(cards[1], 14)
    # 20 points in 20 days, 20 left
    expect(progress(20)).to include(total: 40, finished: 20, left: 20, finish_on: Date.new(2027, 2, 13), estimate_from: nil, pace_per_week: 7.0)
    extra = add(5, day: 19, title: 'Export')
    shown = progress(20)
    expect(shown[:finish_on]).to eq Date.new(2027, 2, 18)
    expect(shown[:growth]).to eq(added: 5, dropped: 0, days: 5, cards: [{ id: extra.id, title: 'Export', on: Date.new(2027, 1, 23), points: 5, was: nil }])
  end

  it 'gives no date before two weeks of history, or without anything finished lately' do
    card = add(5)
    add(5)
    finish(card, 2)
    expect(progress(13)).to include(finish_on: nil, estimate_from: Date.new(2027, 1, 18))
    expect(progress(14)).to include(finish_on: Date.new(2027, 2, 1), estimate_from: nil)
    expect(progress(40)).to include(finish_on: nil, estimate_from: nil, pace_per_week: 0)
  end

  it 'counts a card without points as an average one' do
    done_card = add(4)
    add(8)
    on(1) { board.update!(target_on: Date.new(2027, 3, 1)) }
    finish(done_card, 5)
    add(nil, day: 6)
    expect(progress(15)).to include(total: 18, without_points: 1, growth: a_hash_including(added: 6))
  end

  it 'counts a bigger estimate as added work, but not a first one' do
    small = add(3, title: 'Login')
    blank = add(nil)
    on(1) { board.update!(target_on: Date.new(2027, 3, 1)) }
    on(3) { [[small, 8], [blank, 5]].each { |card, points| card.update!(points:) } }
    shown = progress(4)
    expect(shown[:growth]).to include(added: 5, dropped: 0, cards: [{ id: small.id, title: 'Login', on: Date.new(2027, 1, 7), points: 8, was: 3 }])
    expect(shown[:days].map { |_, total, _| total }).to eq [8, 8, 8, 13, 13]
  end

  it 'drops unfinished cards when they are archived, alone or with their list, and keeps finished ones' do
    kept, gone, listed = Array.new(3) { add(2) }
    on(1) { board.update!(target_on: Date.new(2027, 3, 1)) }
    finish(kept, 2)
    on(3) { Card.find(kept.id).archive! }
    on(4) { gone.archive! }
    on(5) do
      listed.move_to(board.lists.find_by!(name: 'Doing'), 0)
      board.lists.find_by!(name: 'Doing').archive!
    end
    shown = progress(6)
    expect(shown).to include(total: 2, finished: 2, left: 0, finish_on: nil, growth: a_hash_including(added: 0, dropped: 4))
    expect(shown[:days].map { |_, *sums| sums }).to eq [[6, 0], [6, 0], [6, 2], [6, 2], [4, 2], [2, 2], [2, 2]]
  end

  it 'stops counting a card as finished when it is taken out again, and follows a change of finished list' do
    card = add(2)
    finish(card, 1)
    on(2) { Card.find(card.id).move_to(todo, 0) }
    expect(progress(3)[:days].map(&:last)).to eq [0, 0, 0, 0]
    on(3) { board.finish_in(todo) }
    expect(progress(3)[:days].map(&:last)).to eq [0, 0, 2, 2]
  end

  it 'counts cards when points are off, and leaves out repeating ones' do
    add(5)
    repeating = add(5)
    repeating.update!(due_on: Date.new(2027, 1, 4), repeats: 'weekly')
    finish(repeating, 1)
    board.update!(uses_points: false)
    expect(progress(2)).to include(total: 1, finished: 0, without_points: 0)
  end

  it 'has cards whose finish is unknown finished from the start, outside the pace' do
    card = add(3, list: done)
    add(3)
    card.update_columns(entered_list_at: nil, created_at: start - 90.days)
    expect(progress(15)).to include(finished: 3, finish_on: nil, days: a_collection_starting_with([Date.new(2027, 1, 4), 6, 3]))
  end

  it 'starts counting again when the target changes' do
    add(1)
    on(1) { board.update!(target_on: Date.new(2027, 2, 1)) }
    add(1, day: 2)
    on(3) { board.update!(name: 'App 2') }
    expect(progress(4)[:growth][:added]).to eq 1
    on(5) { board.update!(target_on: Date.new(2027, 3, 1)) }
    expect(progress(6)[:growth][:added]).to eq 0
    on(7) { board.update!(target_on: nil) }
    expect(progress(8)).to include(growth: nil, target_set_on: nil)
  end
end
