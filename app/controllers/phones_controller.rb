# The number someone gets texts on
class PhonesController < ApplicationController
  before_action(only: %i[create confirm]) { redirect_to settings_path unless TextService.current }
  # Each code costs money and lands on somebody's phone
  rate_limit to: 5, within: 1.hour, by: -> { current_user.id }, only: :create, with: -> { redirect_to settings_path, alert: 'That’s a lot of codes. Wait an hour, then try again.' }

  def create
    phone = current_user.phone || current_user.build_phone
    phone.assign_attributes(number: params.expect(phone: [:number])[:number], time_zone: Time.zone.tzinfo.name, confirmed_at: nil)
    return show_settings(phone:, status: :unprocessable_content) unless phone.save

    phone.send_code!
    redirect_to settings_path
  rescue TwilioClient::Rejected => error
    phone.destroy!
    redirect_to settings_path, alert: error.code == TwilioClient::Rejected::OPTED_OUT ? 'That number has replied STOP. Text START to us from it, then try again.' : "That number can’t get our texts. Twilio says: #{error.message}"
  rescue TwilioClient::Refused, TwilioClient::Unavailable, TwilioClient::NoAnswer
    phone.destroy!
    redirect_to settings_path, alert: 'The code couldn’t be sent. Try again in a minute, and if it keeps happening, tell whoever runs this server.'
  end

  def confirm
    confirmed = current_user.phone&.confirm!(params.expect(:code))
    redirect_to settings_path, confirmed ? { notice: 'You’ll get texts on this number.' } : { alert: 'That code is wrong or too old. Check it, or send a new one.' }
  end

  def update
    current_user.phone&.update!(params.expect(phone: %i[on_assigned on_comment on_due]).merge(time_zone: Time.zone.tzinfo.name))
    redirect_to settings_path, notice: 'Saved.'
  end

  def destroy
    current_user.phone&.destroy!
    redirect_to settings_path, notice: 'Your number is gone. No more texts.'
  end
end
