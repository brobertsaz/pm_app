class ProfilesController < ApplicationController
  def update
    current_user.assign_attributes(params.expect(user: [:name]))
    current_user.save!(context: :profile)
    head :no_content
  end
end
