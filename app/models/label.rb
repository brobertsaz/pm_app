class Label < ApplicationRecord
  belongs_to :board
  has_many :card_labels, dependent: :destroy

  validates :name, presence: true, length: { maximum: 40 }
  validates :color, inclusion: { in: COLORS }

  def as_props = { id:, name:, color: }
end
