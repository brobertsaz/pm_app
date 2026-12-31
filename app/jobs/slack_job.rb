# What every Slack message does when Slack won't play along
class SlackJob < ActiveJob::Base
  self.log_arguments = false # they can hold what is on people's cards
  discard_on ActiveJob::DeserializationError # the account, card or board is gone
  retry_on SlackClient::Unavailable, wait: :polynomially_longer, attempts: 6 do |_job, _error|
    Rails.logger.error 'A Slack message was given up on: Slack could not be reached'
  end
  rescue_from(SlackClient::NoAnswer) { Rails.logger.error 'Slack never said whether a message went out, so it was left at that' }
  rescue_from(SlackClient::Refused) { Rails.logger.error 'Slack refused the token in Settings, so nothing goes to Slack' }
  rescue_from(SlackClient::Rejected) { |error| Rails.logger.error "Slack wouldn't post a message: #{error.message}" }
end
