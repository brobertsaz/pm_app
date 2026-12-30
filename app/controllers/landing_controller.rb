# What people see before they have an account. "Wobble" is a stand-in name: change it here.
class LandingController < ApplicationController
  NAME = 'Wobble'.freeze
  helper_method :product_name

  skip_before_action :authenticate_user!
  layout 'landing'

  # shortcut: counted in each server's own memory, give production a shared cache store when it runs on more than one
  rate_limit to: 10, within: 10.minutes, only: :join, with: -> { try_again('Too many tries. Wait ten minutes, then try again.', :too_many_requests) }

  def show; end

  # Says the same whether or not the address was already there, so nobody can use it to look people up
  def join
    return redirect_to(root_path, notice: 'joined') if params[:website].present? # people can't see this box, so a bot filled it in

    entry = WaitlistEntry.new(email: params[:email].to_s)
    return try_again('Enter an email address, like name@example.com', :unprocessable_content) unless entry.valid?

    WaitlistEntry.insert({ email: entry.email, created_at: Time.current }, unique_by: :email)
    redirect_to root_path, notice: 'joined'
  end

  private

  def product_name = NAME

  def try_again(message, status)
    @error = message
    render :show, status:
  end
end
