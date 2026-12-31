class ChecklistItemsController < ApplicationController
  def create
    item = find_card(params[:card_id]).checklist_items.create!(item_params)
    render json: item.as_props, status: :created
  end

  def update
    find_item.update!(item_params)
    head :no_content
  end

  def destroy
    find_item.destroy!
    head :no_content
  end

  private

  def find_item = ChecklistItem.where(card: current_user.cards).find(params[:id]).tap { |item| live(item.card.board) }

  def item_params = params.expect(checklist_item: %i[title done due_on])
end
