class ListsController < ApplicationController
  before_action :set_list, except: :create

  def create
    board = live(current_user.boards.find(params[:board_id]))
    list = board.with_lock { board.lists.create!(name: list_params[:name], position: board.lists.active.count) }
    render json: list.as_props.merge(cards: []), status: :created
  end

  def update
    @list.update!(name: list_params[:name]) if list_params.key?(:name)
    @list.board.move_list(@list, list_params[:position].to_i) if list_params.key?(:position)
    @list.board.finish_in(@list) if list_params[:done]
    @list.update!(list_params.slice(:collapsed, :color))
    head :no_content
  end

  # Puts these cards at the end of the list in this order, wherever on the board (or in its archive) they are now
  def arrange
    @list.arrange!(card_ids)
    head :no_content
  end

  def archive_cards
    @list.archive_cards!(card_ids)
    head :no_content
  end

  def archive
    @list.archive!
    head :no_content
  end

  def restore
    @list.restore!
    head :no_content
  end

  # Permanent, so only for what is already archived
  def destroy
    current_user.lists.archived.find(@list.id).destroy!
    head :no_content
  end

  private

  def card_ids = params.expect(card_ids: []).map(&:to_i)

  def set_list = @list = current_user.lists.find(params[:id]).tap { |list| live(list.board) }

  def list_params = params.expect(list: %i[name position done collapsed color])
end
