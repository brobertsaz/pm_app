# What people see before they have an account
class LandingController < ApplicationController
  skip_before_action :authenticate_user!
  layout 'landing'

  # Someone's own install has nothing to show off
  def show
    redirect_to setup_path if Rails.configuration.x.self_hosted
  end
end
