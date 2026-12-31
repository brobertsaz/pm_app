# What people see before they have an account
class LandingController < ApplicationController
  skip_before_action :authenticate_user!
  before_action :set_form, only: :join
  layout 'landing'

  # shortcut: counted in each server's own memory, give production a shared cache store when it runs on more than one
  rate_limit to: 10, within: 10.minutes, only: :join, with: -> { set_form; try_again('Too many tries. Wait ten minutes, then try again.', :too_many_requests) }

  # Someone's own install has nothing to sell them
  def show
    redirect_to setup_path if Rails.configuration.x.self_hosted
  end

  # Says the same whether or not the address was already there, so nobody can use it to look people up
  def join
    # Nobody can see this box, so it is almost always a bot. If it isn't, they must not be told they joined.
    return try_again('That didn’t go through. Try once more.', :unprocessable_content) if params[:leave_blank].present?

    entry = WaitlistEntry.new(email: params[:email].to_s)
    return try_again('Enter an email address, like name@example.com', :unprocessable_content) unless entry.valid?

    WaitlistEntry.insert({ email: entry.email, created_at: Time.current }, unique_by: :email)
    redirect_to root_path(anchor: ('join-end' if @form == 'end')), notice: 'joined'
  end

  private

  # The page has two forms, and people go back to the one they used
  def set_form = @form = params[:form] == 'end' ? 'end' : 'top'

  def try_again(message, status)
    @error = message
    render :show, status:
  end
end
