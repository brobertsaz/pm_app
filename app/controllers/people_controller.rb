class PeopleController < ApplicationController
  # The owner can remove anyone else, and anyone else can leave
  def destroy
    board = live(current_user.boards.find(params[:board_id]))
    owner = board.user_id == current_user.id
    raise ActiveRecord::RecordNotFound unless owner || params[:id].to_i == current_user.id

    person = board.people.where.not(id: board.user_id).find(params[:id])
    board.close_invite! if owner # or the person removed could walk back in with the same link
    board.remove_person!(person)
    ActionCable.server.remote_connections.where(current_user: person).disconnect # their pages connect again, but not to this board
    head :no_content
  end
end
