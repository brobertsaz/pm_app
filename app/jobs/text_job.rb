class TextJob < ActiveJob::Base
  self.log_arguments = false # they hold what is on people's cards
  discard_on ActiveJob::DeserializationError # they took their number away
  retry_on TwilioClient::Unavailable, wait: :polynomially_longer, attempts: 6 do |_job, _error|
    Rails.logger.error 'A text was given up on: Twilio could not be reached'
  end

  def perform(phone, body)
    TextService.current&.text(phone.number, body)
  rescue TwilioClient::Rejected => error
    # They replied STOP. Settings then shows no number, which is the truth.
    return phone.destroy! if error.code == TwilioClient::Rejected::OPTED_OUT

    Rails.logger.error "Twilio wouldn't send a text: #{error.code} #{error.message}"
  rescue TwilioClient::NoAnswer
    Rails.logger.error 'Twilio never said whether a text went out, so it was left at that'
  rescue TwilioClient::Refused
    Rails.logger.error 'Twilio refused the keys in Settings, so no texts are going out'
  end
end
