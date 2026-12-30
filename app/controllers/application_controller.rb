class ApplicationController < ActionController::Base
  before_action :authenticate_user!

  rescue_from ActiveRecord::RecordInvalid do |error|
    render json: { error: error.record.errors.full_messages.to_sentence }, status: :unprocessable_content
  end

  private

  # Everything is looked up through the signed-in user, so another user's records are simply not found
  def find_card(id) = current_user.cards.find(id)
end
