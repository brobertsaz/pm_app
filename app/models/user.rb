class User < ApplicationRecord
  # Nobody can make an account while there is only a waitlist. Start the server with OPEN_SIGNUPS=1 to let them.
  devise :database_authenticatable, :recoverable, :rememberable, :trackable, :validatable
  devise :registerable if ENV['OPEN_SIGNUPS'].present?

  has_many :boards, dependent: :destroy
  has_many :lists, through: :boards
  has_many :cards, through: :lists
  has_many :comments, dependent: :destroy
end
