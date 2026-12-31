class User < ApplicationRecord
  # Nobody can make an account while there is only a waitlist. Start the server with OPEN_SIGNUPS=1 to let them.
  devise :database_authenticatable, :rememberable, :trackable, :validatable
  # shortcut: an install can't send email, so it offers no reset link (the README has a command), add mail settings with notifications
  devise :recoverable unless Rails.configuration.x.self_hosted
  devise :registerable if ENV['OPEN_SIGNUPS'].present?

  has_many :owned_boards, class_name: 'Board', dependent: :destroy, inverse_of: :user
  has_many :memberships, dependent: :destroy
  has_many :assignments, dependent: :destroy
  # Every board they can use, their own and those they were invited to. All access is looked up through this.
  has_many :boards, through: :memberships
  has_many :lists, through: :boards
  has_many :cards, through: :lists
  has_many :comments, dependent: :destroy
  has_one :phone, dependent: :destroy

  before_create { self.admin = User.none? } # the first account runs the server

  MAX_NAME = 60
  normalizes :name, with: ->(name) { name.squish }
  validates :name, length: { maximum: MAX_NAME }
  validates :name, presence: true, on: :profile # accounts from before there were names may not have one

  # What is theirs to do: cards they are on, and everything on boards nobody else uses
  def own_cards
    shared = Membership.where(board_id: memberships.select(:board_id)).group(:board_id).having('COUNT(*) > 1').select(:board_id)
    cards.where.not(lists: { board_id: shared }).or(cards.where(id: assignments.select(:card_id)))
  end

  def display_name = name.presence || email.split('@').first
end
