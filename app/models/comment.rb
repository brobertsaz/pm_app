class Comment < ApplicationRecord
  belongs_to :card
  belongs_to :user

  validates :body, presence: true

  def as_props = { id:, body:, author: user.email, created_at: }
end
