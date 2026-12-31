class CardsController < ApplicationController
  before_action :set_card, except: :create

  def show
    render json: @card.as_details
  end

  def create
    list = List.active.where(board: current_user.boards).find(params[:list_id])
    live(list.board)
    render json: list.add_card!(on_board(list.board, params.expect(card: [:title, :due_on, { person_ids: [] }]))).as_front, status: :created
  end

  def update
    @card.update!(on_board(@card.board, params.expect(card: [:title, :description, :due_on, :repeats, { label_ids: [], person_ids: [] }])))
    render json: @card.as_front
  end

  def move
    target = @card.board.lists.active.find(params.expect(:list_id))
    change = @card.move_to(target, params.expect(:position).to_i)
    render json: { card: @card.reload.as_front, added: change[:added]&.as_front, removed: change[:removed] }
  end

  def archive
    @card.archive!
    head :no_content
  end

  def restore
    @card.restore!
    head :no_content
  end

  # Permanent, so only for what is already archived
  def destroy
    Card.archived.find(@card.id).destroy!
    head :no_content
  end

  private

  # Leaves out labels and people that aren't on the card's board
  def on_board(board, attributes)
    attributes[:label_ids] = board.labels.where(id: attributes[:label_ids]).ids if attributes.key?(:label_ids)
    attributes[:person_ids] = board.people.where(id: attributes[:person_ids]).ids if attributes.key?(:person_ids)
    attributes
  end

  def set_card = @card = find_card(params[:id])
end
