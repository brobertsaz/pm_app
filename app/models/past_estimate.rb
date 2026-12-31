# What a card's points were, until created_at
class PastEstimate < ApplicationRecord
  belongs_to :card
end
