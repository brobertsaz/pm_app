# Runs every quarter of an hour (config/recurring.yml), since morning comes at different times
class DueTextsJob < ActiveJob::Base
  def perform
    Phone.confirmed.where(on_due: true).includes(:user).find_each(&:tell_due) if TextService.current
  end
end
