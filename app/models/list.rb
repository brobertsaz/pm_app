class List < ApplicationRecord
  include Archivable

  belongs_to :board
  has_many :cards, dependent: :destroy

  validates :name, presence: true, length: { maximum: 80 }

  def add_card!(attributes)
    board.with_lock { cards.create!(attributes.to_h.merge(position: cards.active.count)) }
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

  def as_props = { id:, name:, done: }
end
