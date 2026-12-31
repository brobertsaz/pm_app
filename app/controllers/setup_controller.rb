# The first page of a new install, where its first account is made. Once there is one, people join by invite.
class SetupController < ApplicationController
  skip_before_action :authenticate_user!
  before_action { redirect_to new_user_session_path if !Rails.configuration.x.self_hosted || User.exists? }

  def show = @user = User.new

  def create
    @user = User.new(params.expect(user: %i[name email password]))
    made = User.transaction do
      User.connection.execute('LOCK TABLE users IN SHARE ROW EXCLUSIVE MODE') # so two people can't both be first
      next if User.exists?

      @user.save(context: :profile)
    end
    return redirect_to(new_user_session_path) if made.nil?
    return render(:show, status: :unprocessable_content) unless made

    sign_in @user
    redirect_to boards_path
  end
end
