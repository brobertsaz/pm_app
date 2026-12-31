class Board < ApplicationRecord
  INVITE_LASTS = 7.days

  belongs_to :user # who owns it
  has_many :memberships, dependent: :destroy
  has_many :people, through: :memberships, source: :user
  has_many :lists, dependent: :destroy
  has_many :cards, through: :lists
  has_many :labels, dependent: :destroy

  validates :name, presence: true, length: { maximum: 80 }
  validates :color, inclusion: { in: COLORS }

  # The work there is when a target is set is what was agreed to. A new date is a new agreement.
  before_save { self.target_set_at = target_on && Time.current if target_on_changed? }

  # Set by an import, which brings its own lists
  attr_accessor :without_lists

  after_create { memberships.create!(user:) }
  after_create :add_starting_lists, unless: :without_lists

  def done_list = lists.detect(&:done)

  def move_list(list, index)
    with_lock do
      siblings = lists.active.where.not(id: list.id).order(:position, :id).to_a
      List.write_order(siblings.insert(index.clamp(0, siblings.size), list))
    end
  end

  def self.invited_by(token) = where(invite_expires_at: Time.current..).find_by(invite_token: token)

  def open_invite! = update!(invite_token: SecureRandom.urlsafe_base64(24), invite_expires_at: INVITE_LASTS.from_now)

  def invite_open? = invite_token.present? && invite_expires_at&.future?

  def close_invite! = update!(invite_token: nil, invite_expires_at: nil)

  def add_person!(person) = memberships.find_or_create_by!(user: person)

  # Their comments stay
  def remove_person!(person)
    transaction do
      Assignment.where(user: person, card: cards).delete_all
      memberships.where(user: person).destroy_all
    end
  end

  # The one list whose cards count as finished
  def finish_in(list)
    with_lock do
      lists.where(done: true).where.not(id: list.id).update_all(done: false)
      list.update!(done: true)
    end
  end

  def as_props
    active = lists.active.order(:position).includes(cards: Card::FRONT)
    {
      id:, name:, color:, uses_points:, trello: TrelloDownload.progress(self),
      labels: labels.order(:id).map(&:as_props),
      owner_id: user_id, people: people.sort_by { |p| [p.display_name.downcase, p.id] }.map { |p| { id: p.id, name: p.display_name } },
      lists: active.map { |list| list.as_props.merge(cards: list.cards.reject(&:archived?).sort_by(&:position).map(&:as_front)) }
    }
  end

  private

  def add_starting_lists
    ['To do', 'Doing', 'Done'].each_with_index { |name, position| lists.create!(name:, position:, done: name == 'Done') }
  end
end
