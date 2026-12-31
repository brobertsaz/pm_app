class Card < ApplicationRecord
  include Archivable

  MAX_FILE_SIZE = 25.megabytes
  # What every browser can show
  IMAGES = %w[image/png image/jpeg image/gif image/webp].freeze
  # What the face of a card shows
  FRONT = [:labels, :people, :checklist_items, :comments, :files_attachments, :card_blocks].freeze
  # How far the nth repeat is from the first
  REPEATS = {
    'daily' => ->(n) { n.days }, 'weekdays' => ->(n) { n.days }, 'weekly' => ->(n) { n.weeks },
    'fortnightly' => ->(n) { (2 * n).weeks }, 'monthly' => ->(n) { n.months }, 'yearly' => ->(n) { n.years }
  }.freeze

  belongs_to :list
  has_one :board, through: :list
  has_many :card_labels, dependent: :destroy
  has_many :labels, through: :card_labels
  has_many :assignments, dependent: :destroy
  has_many :people, through: :assignments, source: :user
  has_many :checklist_items, dependent: :destroy
  has_many :comments, dependent: :destroy
  has_many :past_estimates, dependent: :destroy
  has_many :card_blocks, dependent: :destroy
  has_many :blockers, through: :card_blocks
  has_many :blocking, class_name: 'CardBlock', foreign_key: :blocker_id, dependent: :destroy, inverse_of: :blocker
  belongs_to :repeated_from, class_name: 'Card', optional: true
  has_many_attached :files

  validates :title, presence: true, length: { maximum: 500 }

  validates :points, numericality: { only_integer: true, in: 0..999 }, allow_nil: true
  validates :repeats, inclusion: { in: REPEATS.keys }, allow_nil: true

  before_validation { self.repeats = nil if due_on.nil? } # nothing to count from

  # When a card in the finished list got there is when it was finished, whichever list that is.
  # shortcut: undoing a move out of that list counts as finishing it again now; keep every move when that matters
  before_save { self.entered_list_at = Time.current if will_save_change_to_list_id? }
  # A first estimate says what the card always was. Only changing one is a change in the work.
  before_update { past_estimates.create!(points: points_was) if points_changed? && points_was }

  # Repeating cards and their copies never come to an end
  scope :one_off, -> { where(repeats: nil, repeated_from_id: nil).where.not(id: Card.where.not(repeated_from_id: nil).select(:repeated_from_id)) }
  scope :on_board, -> { active.where(list: List.active) }
  scope :unfinished, -> { active.where(list: List.active.where(done: false)) }
  scope :due, -> { unfinished.where.not(due_on: nil).order(:due_on, :id) }
  # Anywhere on the card: title, description, comments, checklist or file names
  scope :mentioning, ->(word) {
    where(<<~SQL.squish, match: "%#{sanitize_sql_like(word)}%")
      cards.title ILIKE :match OR cards.description ILIKE :match
      OR cards.id IN (SELECT card_id FROM comments WHERE body ILIKE :match)
      OR cards.id IN (SELECT card_id FROM checklist_items WHERE title ILIKE :match)
      OR cards.id IN (SELECT record_id FROM active_storage_attachments a JOIN active_storage_blobs b ON b.id = a.blob_id
                      WHERE a.record_type = 'Card' AND b.filename ILIKE :match)
    SQL
  }
  # Every word has to be somewhere on the card, archived or not; what is still on a board comes first
  scope :matching, ->(words) {
    words.reduce(all) { |cards, word| cards.mentioning(word) }.joins(:list)
         .order(Arel.sql('cards.archived_at IS NOT NULL OR lists.archived_at IS NOT NULL'), updated_at: :desc)
  }

  def move_to(target, index)
    target.board.with_lock do
      previous = list
      siblings = target.cards.active.where.not(id:).order(:position, :id).to_a
      update!(list: target)
      Card.write_order(siblings.insert(index.clamp(0, siblings.size), self))
      change = follow_repeat(previous, target)
      Card.write_order(previous.cards.active.order(:position, :id)) if previous != target
      change
    end
  end

  # Finishing a repeating card leaves the next one where it was. Taking it out of finished again takes that one back.
  def follow_repeat(previous, target)
    return {} if previous.done == target.done

    target.done ? { added: add_next(previous) } : { removed: take_back_next }
  end

  def archive!
    list.board.with_lock do
      update!(archived_at: Time.current)
      Card.write_order(list.cards.active.order(:position, :id))
    end
  end

  # Back to its own list, or to the board's first list if that one is archived
  def restore!
    list.board.with_lock do
      home = list.archived? ? list.board.lists.active.order(:position).first! : list
      update!(list: home, archived_at: nil, position: home.cards.active.count)
    end
  end

  # How a text names this card. Plain characters only: one curly quote more than doubles what a text costs.
  def mention(says: nil)
    link = "#{Rails.configuration.x.url}/boards/#{list.board_id}?card=#{id}" if Rails.configuration.x.url
    [%("#{title.truncate(80, omission: '...')}" (#{board.name})#{": #{says.squish.truncate(140, omission: '...')}" if says}), link].compact.join(' ')
  end

  def as_front
    {
      id:, title:, due_on:, repeats:, points:, position:, list_id:,
      blocker_ids: card_blocks.map(&:blocker_id),
      label_ids: labels.map(&:id),
      person_ids: people.map(&:id),
      described: description.present?,
      checked: checklist_items.count(&:done),
      checklist: checklist_items.size,
      comments: comments.size,
      files: files_attachments.size
    }
  end

  def as_details
    as_front.merge(
      description:,
      archived: archived? || list.archived?,
      list: list.as_props,
      blockers: blockers.order(:id).map { |c| { id: c.id, title: c.title } },
      checklist_items: checklist_items.sort_by(&:id).map(&:as_props),
      comment_list: comments.includes(:user).order(created_at: :desc).map(&:as_props),
      file_list: files_attachments.includes(:blob).order(:id).map { |f| { id: f.id, name: f.filename.to_s, size: f.byte_size, image: IMAGES.include?(f.content_type) } }
    )
  end

  # The first repeat after today, or after the due date when finished early.
  # shortcut: monthly from the 31st settles on the 28th after a February; keep the original day when that matters
  def next_due
    after = [due_on, Date.current].max
    (1..).each do |n|
      day = due_on + REPEATS.fetch(repeats).call(n)
      return day if day > after && !(repeats == 'weekdays' && day.on_weekend?)
    end
  end

  private

  def add_next(home)
    return unless repeats

    day = next_due
    following = home.cards.create!(title:, description:, repeats:, points:, due_on: day, repeated_from: self, position: home.cards.active.count)
    following.labels = labels
    following.people = people
    checklist_items.order(:id).each { |i| following.checklist_items.create!(title: i.title, due_on: i.due_on && (i.due_on + (day - due_on))) }
    following.update_columns(updated_at: following.created_at) # equal until someone changes it
    update!(repeats: nil)
    following
  end

  def take_back_next
    following = Card.find_by(repeated_from_id: id)
    return if following.nil? || following.updated_at != following.created_at

    update!(repeats: following.repeats)
    following.destroy!
    Card.write_order(following.list.cards.active.order(:position, :id))
    following.id
  end
end
