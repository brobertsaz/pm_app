class Card < ApplicationRecord
  include Archivable

  MAX_FILE_SIZE = 25.megabytes
  # What the face of a card shows
  FRONT = [:labels, :checklist_items, :comments, :files_attachments].freeze

  belongs_to :list
  has_one :board, through: :list
  has_many :card_labels, dependent: :destroy
  has_many :labels, through: :card_labels
  has_many :checklist_items, dependent: :destroy
  has_many :comments, dependent: :destroy
  has_many_attached :files

  validates :title, presence: true, length: { maximum: 500 }

  # Unfinished cards with a due date, on lists that are still on their board
  scope :due, -> {
    active.where.not(due_on: nil).joins(:list).merge(List.active.where(done: false)).order(:due_on, :id)
  }

  def move_to(target, index)
    target.board.with_lock do
      previous = list
      siblings = target.cards.active.where.not(id:).order(:position, :id).to_a
      update!(list: target)
      Card.write_order(siblings.insert(index.clamp(0, siblings.size), self))
      Card.write_order(previous.cards.active.order(:position, :id)) if previous != target
    end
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

  def as_front
    {
      id:, title:, due_on:, position:, list_id:,
      label_ids: labels.map(&:id),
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
      checklist_items: checklist_items.sort_by(&:id).map(&:as_props),
      comment_list: comments.includes(:user).order(created_at: :desc).map(&:as_props),
      file_list: files_attachments.includes(:blob).order(:id).map { |f| { id: f.id, name: f.filename.to_s, size: f.byte_size } }
    )
  end
end
