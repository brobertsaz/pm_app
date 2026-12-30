class ChecklistItem < ApplicationRecord
  belongs_to :card

  validates :title, presence: true, length: { maximum: 300 }

  def as_props = { id:, title:, done: }
end
