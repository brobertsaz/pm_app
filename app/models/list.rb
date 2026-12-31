class List < ApplicationRecord
  include Archivable

  belongs_to :board
  has_many :cards, dependent: :destroy

  # Given out in turn, so neighbours differ. Green is kept for finished cards.
  CYCLE = %w[blue violet orange teal rose yellow].freeze

  validates :name, presence: true, length: { maximum: 80 }
  validates :color, inclusion: { in: COLORS }

  before_validation(on: :create) { self.color ||= done ? 'green' : CYCLE[position.to_i % CYCLE.size] }

  def add_card!(attributes)
    board.with_lock { cards.create!(attributes.to_h.merge(position: cards.active.count)) }
  end

  def arrange!(ids)
    board.with_lock do
      found = board.cards.where(id: ids).includes(:list).index_by(&:id)
      moving = ids.uniq.filter_map { |id| found[id] }
      sources = moving.map(&:list).uniq - [self]
      moving.each do |card|
        previous = card.list
        card.update!(list: self, archived_at: nil)
        card.follow_repeat(previous, self)
      end
      Card.write_order(cards.active.where.not(id: moving).order(:position, :id).to_a + moving)
      sources.each { |list| Card.write_order(list.cards.active.order(:position, :id)) }
    end
  end

  def archive_cards!(ids)
    board.with_lock do
      cards.active.where(id: ids).find_each { |card| card.update!(archived_at: Time.current) }
      Card.write_order(cards.active.order(:position, :id))
    end
  end

  def archive!
    if done
      errors.add(:base, 'Choose another list for finished cards before archiving this one')
      raise ActiveRecord::RecordInvalid, self
    end

    board.with_lock do
      update!(archived_at: Time.current)
      List.write_order(board.lists.active.order(:position, :id))
    end
  end

  def restore!
    board.with_lock { update!(archived_at: nil, position: board.lists.active.count) }
  end

  def as_props = { id:, name:, done:, collapsed:, color: }
end
