# Where an invite link leads. Whoever has the link can join its board, and make an account to do it.
class InvitesController < ApplicationController
  skip_before_action :authenticate_user!
  rate_limit to: 20, within: 10.minutes, only: :create, with: -> { redirect_to invite_path(params[:token]), alert: 'Too many tries. Wait ten minutes, then try again.' }
  before_action :set_board

  def show
    return redirect_to(@board) if current_user&.boards&.exists?(@board.id)

    @user = User.new
    store_location_for(:user, invite_path(params[:token])) # signing in comes back here
  end

  def create
    unless current_user
      @user = User.new(params.expect(user: %i[name email password]))
      return render(:show, status: :unprocessable_content) unless @user.save(context: :profile)

      sign_in @user
    end
    live(@board).add_person!(current_user)
    redirect_to @board
  end

  private

  def set_board
    @board = Board.invited_by(params[:token])
    render :closed, status: :not_found unless @board
  end
end
