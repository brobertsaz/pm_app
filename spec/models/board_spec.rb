RSpec.describe Board do
  let(:user) { User.create!(email: 'a@example.com', password: 'password') }
  let(:board) { user.owned_boards.create!(name: 'Kitchen') }
  let(:todo) { board.lists.find_by!(name: 'To do') }
  let(:doing) { board.lists.find_by!(name: 'Doing') }
  let(:done) { board.lists.find_by!(name: 'Done') }

  def titles(list) = list.cards.active.order(:position).pluck(:title, :position)

  it 'starts with three lists, the last for finished cards' do
    expect(board.lists.order(:position).pluck(:name, :done)).to eq [['To do', false], ['Doing', false], ['Done', true]]
  end

  it 'keeps exactly one list for finished cards' do
    board.finish_in(doing)
    expect(board.lists.where(done: true)).to eq [doing]
  end

  describe 'card order' do
    let!(:cards) { %w[a b c].map { |title| todo.add_card!(title:) } }

    it 'moves a card within its list' do
      cards[0].move_to(todo, 2)
      expect(titles(todo)).to eq [['b', 0], ['c', 1], ['a', 2]]
    end

    it 'moves a card between lists and closes the gap' do
      doing.add_card!(title: 'x')
      cards[1].move_to(doing, 0)
      expect(titles(todo)).to eq [['a', 0], ['c', 1]]
      expect(titles(doing)).to eq [['b', 0], ['x', 1]]
    end

    it 'treats a position past the end as last' do
      cards[0].move_to(doing, 99)
      expect(titles(doing)).to eq [['a', 0]]
    end

    it 'closes the gap on archive and restores to the end' do
      cards[0].archive!
      expect(titles(todo)).to eq [['b', 0], ['c', 1]]
      cards[0].restore!
      expect(titles(todo)).to eq [['b', 0], ['c', 1], ['a', 2]]
    end

    it 'restores a card to the first list when its own is archived' do
      cards[0].archive!
      todo.archive!
      cards[0].reload.restore!
      expect(titles(doing)).to eq [['a', 0]]
    end
  end

  it 'reorders lists' do
    board.move_list(done, 0)
    expect(board.lists.active.order(:position).pluck(:name)).to eq ['Done', 'To do', 'Doing']
  end

  it 'will not archive the list for finished cards' do
    expect { done.archive! }.to raise_error(ActiveRecord::RecordInvalid, /Choose another list/)
    expect(done.reload).not_to be_archived
  end

  it 'lists as due only dated, unfinished cards that are still on a board' do
    due = todo.add_card!(title: 'due', due_on: '2026-01-02')
    todo.add_card!(title: 'undated')
    done.add_card!(title: 'finished', due_on: '2026-01-02')
    todo.add_card!(title: 'archived', due_on: '2026-01-02').archive!
    doing.add_card!(title: 'on an archived list', due_on: '2026-01-02')
    doing.archive!

    expect(user.cards.due).to eq [due]
  end
end
