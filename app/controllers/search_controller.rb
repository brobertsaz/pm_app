class SearchController < ApplicationController
  LIMIT = 50

  def show
    @query = params[:q].to_s.strip
    return @cards = Card.none if @query.empty?

    @words = @query.split.uniq
    # Every word has to be somewhere on the card, archived or not; what is still on a board comes first
    @cards = @words.reduce(current_user.cards) { |cards, word| cards.mentioning(word) }
                   .joins(:list).includes(:comments, :checklist_items, files_attachments: :blob, list: :board)
                   .order(Arel.sql('cards.archived_at IS NOT NULL OR lists.archived_at IS NOT NULL'), updated_at: :desc).limit(LIMIT)
  end
end
