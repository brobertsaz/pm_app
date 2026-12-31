# What the whole server uses, for whoever runs it
class SettingsController < ApplicationController
  def show = current_user.admin? ? show_settings : redirect_to(account_path)
end
