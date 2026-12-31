class SearchController < ApplicationController
  LIMIT = 50

  def show
    @query = params[:q].to_s.strip
    return @cards = Card.none if @query.empty?

    @words = @query.split.uniq
    @cards = current_user.cards.matching(@words).includes(:comments, :checklist_items, files_attachments: :blob, list: :board).limit(LIMIT)
  end
end
