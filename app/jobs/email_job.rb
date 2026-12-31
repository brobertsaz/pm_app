# What every email does when the mail server won't play along
class EmailJob < ActiveJob::Base
  self.log_arguments = false # they can hold what is on people's cards
  discard_on ActiveJob::DeserializationError # the account or card is gone
  retry_on MailService::Unreachable, wait: :polynomially_longer, attempts: 6 do |_job, _error|
    Rails.logger.error 'An email was given up on: the mail server could not be reached'
  end
  rescue_from(MailService::Refused) { Rails.logger.error 'The mail server refused the username and password in Settings, so no emails are going out' }
  rescue_from(MailService::Rejected) { |error| Rails.logger.error "The mail server wouldn't send an email: #{error.message}" }
end
