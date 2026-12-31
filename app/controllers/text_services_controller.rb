# The server's Twilio keys, for whoever runs it
class TextServicesController < ApplicationController
  before_action { raise ActiveRecord::RecordNotFound unless current_user.admin? }

  def update
    service = TextService.current || TextService.new
    changes = params.expect(text_service: %i[account_sid auth_token sender])
    # The page never shows the token, so an empty box keeps it. A different account needs its own.
    changes.delete(:auth_token) if changes[:auth_token].blank? && service.persisted? && changes[:account_sid].to_s.strip == service.account_sid
    service.assign_attributes(changes)
    return show_settings(service:, status: :unprocessable_content) unless service.valid?

    service.check!
    service.save!
    redirect_to settings_path, notice: 'Twilio is connected. Add your own number under Account to try it.'
  rescue TwilioClient::Refused
    service.errors.add(:base, 'Twilio didn’t accept that Account SID and Auth token. Copy both again from the Twilio console.')
    show_settings(service:, status: :unprocessable_content)
  rescue TwilioClient::Unavailable, TwilioClient::NoAnswer
    service.errors.add(:base, 'Twilio can’t be reached right now. Try again in a minute.')
    show_settings(service:, status: :unprocessable_content)
  end

  def destroy
    TextService.current&.destroy!
    redirect_to settings_path, notice: 'Twilio is disconnected. Nobody gets texts now.'
  end
end
