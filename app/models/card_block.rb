# "card" has to wait until "blocker" is finished
class CardBlock < ApplicationRecord
  belongs_to :card
  belongs_to :blocker, class_name: 'Card'

  validates :blocker_id, uniqueness: { scope: :card_id, message: 'is already on the list' }
  validate :never_waits_for_itself

  # Those whose blocker isn't finished
  scope :unfinished, -> { where(blocker: Card.unfinished) }

  private

  def never_waits_for_itself
    seen = []
    ids = [blocker_id]
    until ids.empty?
      return errors.add(:base, 'That card is already waiting for this one') if ids.include?(card_id)

      seen |= ids
      ids = CardBlock.where(card_id: ids).pluck(:blocker_id) - seen
    end
  end
end
