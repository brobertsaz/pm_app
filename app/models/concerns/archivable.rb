module Archivable
  extend ActiveSupport::Concern

  included do
    scope :active, -> { where(archived_at: nil) }
    scope :archived, -> { where.not(archived_at: nil) }
  end

  def archived? = archived_at.present?

  class_methods do
    # Positions of active siblings always run 0, 1, 2..., so a position is also an index.
    def write_order(records)
      records.each_with_index { |record, index| record.update_columns(position: index) if record.position != index }
    end
  end
end
