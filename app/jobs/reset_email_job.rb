# The link is made here rather than handed over, so it is never written to the jobs table
class ResetEmailJob < ActiveJob::Base
  discard_on ActiveJob::DeserializationError # their account is gone
  retry_on MailService::Unreachable, wait: :polynomially_longer, attempts: 6 do |_job, _error|
    Rails.logger.error 'A password reset was given up on: the mail server could not be reached'
  end

  def perform(user)
    user.email_reset_link
  rescue MailService::Refused
    Rails.logger.error 'The mail server refused the username and password in Settings, so no emails are going out'
  rescue MailService::Rejected => error
    Rails.logger.error "The mail server wouldn't send a password reset: #{error.message}"
  end
end
