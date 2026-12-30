class ChecklistItem < ApplicationRecord
  belongs_to :card, touch: true

  validates :title, presence: true, length: { maximum: 17_000 } # room for Trello's 16,384 and a checklist name

  # Unfinished steps with a date, on cards that are themselves unfinished
  scope :due, -> { where(done: false).where.not(due_on: nil).where(card: Card.unfinished).order(:due_on, :id) }

  def as_props = { id:, title:, done:, due_on: }
end
