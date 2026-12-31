# The owner's switch for a board's invite link
class BoardInvitesController < ApplicationController
  before_action { @board = live(current_user.owned_boards.find(params[:board_id])) }

  def create
    @board.open_invite!
    render json: invite_props(@board), status: :created
  end

  def destroy
    @board.close_invite!
    head :no_content
  end
end
