class SearchController < ApplicationController
  LIMIT = 50

  def show
    @query = params[:q].to_s.strip
    return @cards = Card.none if @query.empty?

    match = "%#{Card.sanitize_sql_like(@query)}%"
    @cards = current_user.cards.active.merge(List.active)
                         .where('cards.title ILIKE :match OR cards.description ILIKE :match', match:)
                         .includes(list: :board).order(updated_at: :desc).limit(LIMIT)
  end
end
