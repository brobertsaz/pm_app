class CardsController < ApplicationController
  before_action :set_card, except: :create

  def show
    render json: @card.as_details
  end

  def create
    list = List.active.where(board: current_user.boards).find(params[:list_id])
    render json: list.add_card!(params.expect(card: %i[title due_on])).as_front, status: :created
  end

  def update
    attributes = params.expect(card: [:title, :description, :due_on, :repeats, { label_ids: [] }])
    if attributes.key?(:label_ids)
      attributes[:label_ids] = @card.board.labels.where(id: attributes[:label_ids]).ids
    end
    @card.update!(attributes)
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

  def set_card = @card = find_card(params[:id])
end
