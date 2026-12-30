class Board < ApplicationRecord
  belongs_to :user
  has_many :lists, dependent: :destroy
  has_many :cards, through: :lists
  has_many :labels, dependent: :destroy

  validates :name, presence: true, length: { maximum: 80 }
  validates :color, inclusion: { in: COLORS }

  # Set by an import, which brings its own lists
  attr_accessor :without_lists

  after_create :add_starting_lists, unless: :without_lists

  def done_list = lists.detect(&:done)

  def move_list(list, index)
    with_lock do
      siblings = lists.active.where.not(id: list.id).order(:position, :id).to_a
      List.write_order(siblings.insert(index.clamp(0, siblings.size), list))
    end
  end

  # The one list whose cards count as finished
  def finish_in(list)
    with_lock do
      lists.where(done: true).where.not(id: list.id).update_all(done: false)
      list.update!(done: true)
    end
  end

  def as_props
    active = lists.active.order(:position).includes(cards: Card::FRONT)
    {
      id:, name:, color:, trello: TrelloDownload.progress(self),
      labels: labels.order(:id).map(&:as_props),
      lists: active.map { |list| list.as_props.merge(cards: list.cards.reject(&:archived?).sort_by(&:position).map(&:as_front)) }
    }
  end

  private

  def add_starting_lists
    ['To do', 'Doing', 'Done'].each_with_index { |name, position| lists.create!(name:, position:, done: name == 'Done') }
  end
end
