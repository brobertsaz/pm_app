class CardBlocksController < ApplicationController
  before_action { @card = find_card(params[:card_id]) }

  def create
    @card.card_blocks.create!(blocker: @card.board.cards.find(params.expect(:blocker_id)))
    render json: @card.reload.as_details, status: :created
  end

  # :id is the card it was waiting for
  def destroy
    @card.card_blocks.find_by!(blocker_id: params[:id]).destroy!
    render json: @card.reload.as_details
  end
end
