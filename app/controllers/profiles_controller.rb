class ProfilesController < ApplicationController
  def update
    current_user.assign_attributes(params.expect(user: [:name]))
    current_user.save!(context: :profile)
    current_user.boards.each { |board| live(board) }
    head :no_content
  end
end
