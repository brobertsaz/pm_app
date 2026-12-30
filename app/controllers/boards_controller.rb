class BoardsController < ApplicationController
  before_action :set_board, except: %i[index create]

  def index
    open = current_user.cards.active.joins(:list).merge(List.active.where(done: false)).group('lists.board_id').count
    @props = {
      boards: current_user.boards.order(:name).map { |b| { id: b.id, name: b.name, color: b.color, open: open.fetch(b.id, 0) } }
    }
  end

  def show
    # A link straight to a card brings its details along, so the dialog opens at full size
    linked = @board.cards.active.find_by(id: params[:card]) if params[:card]
    @props = { board: @board.as_props, linked: linked&.as_details }
    respond_to do |format|
      format.html
      format.json { render json: @props[:board] }
    end
  end

  def create
    board = current_user.boards.create!(board_params)
    render json: { id: board.id }, status: :created
  end

  def update
    @board.update!(board_params)
    head :no_content
  end

  def destroy
    @board.destroy!
    head :no_content
  end

  def archive
    render json: {
      lists: @board.lists.archived.order(archived_at: :desc).map { |l| { id: l.id, name: l.name, cards: l.cards.size } },
      cards: @board.cards.archived.order(archived_at: :desc).map { |c| { id: c.id, title: c.title } }
    }
  end

  private

  def set_board = @board = current_user.boards.find(params[:id])

  def board_params = params.expect(board: %i[name color])
end
