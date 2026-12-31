# Someone who can use a board. The owner has one too.
class Membership < ApplicationRecord
  belongs_to :board
  belongs_to :user
end
