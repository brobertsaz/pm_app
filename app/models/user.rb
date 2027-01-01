class User < ApplicationRecord
  include Notifiable

  # Nobody can make an account without an invite. Start the server with OPEN_SIGNUPS=1 to let them.
  devise :database_authenticatable, :recoverable, :rememberable, :trackable, :validatable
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
  has_many :access_tokens, dependent: :destroy

  before_create { self.admin = User.none? } # the first account runs the server
  # Whoever knew the old password may have made these
  after_update { access_tokens.destroy_all if saved_change_to_encrypted_password? }

  MAX_NAME = 60
  normalizes :name, with: ->(name) { name.squish }
  validates :name, length: { maximum: MAX_NAME }
  validates :name, presence: true, on: :profile # accounts from before there were names may not have one

  # The ones someone else owns
  def joined_boards = boards.where.not(user_id: id)

  # What is theirs to do: cards they are on, and everything on boards nobody else uses
  def own_cards
    shared = Membership.where(board_id: memberships.select(:board_id)).group(:board_id).having('COUNT(*) > 1').select(:board_id)
    cards.where.not(lists: { board_id: shared }).or(cards.where(id: assignments.select(:card_id)))
  end

  # Devise calls this when someone asks for a new password. Sent later, so the answer takes as long for an address nobody has.
  def send_reset_password_instructions = ResetEmailJob.perform_later(self)

  def email_reset_link = MailService.current&.then { |mail| mail.deliver(Mailer.reset(self, set_reset_password_token)) }

  def display_name = name.presence || email.split('@').first
end
