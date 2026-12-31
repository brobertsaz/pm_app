class ApplicationController < ActionController::Base
  # A stand-in name: change it here, in public/*.html and in the pictures
  NAME = 'Wobble'.freeze
  helper_method :product_name

  before_action :authenticate_user!
  around_action :use_reader_time_zone

  rescue_from ActiveRecord::RecordInvalid do |error|
    render json: { error: error.record.errors.full_messages.to_sentence }, status: :unprocessable_content
  end

  private

  def product_name = NAME

  # Set by the page. Without it, "today" would be the server's, which can already be tomorrow.
  def use_reader_time_zone(&) = Time.use_zone(ActiveSupport::TimeZone[cookies[:time_zone].to_s] || Time.zone, &)

  # Everything is looked up through the signed-in user, so another user's records are simply not found
  def find_card(id) = current_user.cards.find(id)
end
