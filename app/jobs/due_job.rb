# Runs every quarter of an hour (config/recurring.yml), since morning comes at different times
class DueJob < ActiveJob::Base
  def perform
    User.hearing_what_is_due.find_each(&:notify_due) if MailService.current || TextService.current || SlackService.current
  end
end
