# Everyone with an account, for whoever runs the server
class ServerPeopleController < ApplicationController
  before_action { raise ActiveRecord::RecordNotFound unless current_user.admin? }

  # Takes someone off every board they were invited to. Their account and their own boards stay.
  def destroy
    person = User.where.not(id: current_user.id).find(params[:id])
    boards = person.joined_boards.to_a
    Board.transaction do
      boards.each do |board|
        live(board).close_invite! # or they could walk back in with the same link
        board.remove_person!(person)
      end
    end
    hang_up_on(person)
    redirect_to settings_path(anchor: 'people'), notice: "#{person.display_name} is off every board they were invited to."
  end
end
