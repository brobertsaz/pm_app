# The server's mail settings, for whoever runs it
class MailServicesController < ApplicationController
  before_action { raise ActiveRecord::RecordNotFound unless current_user.admin? }

  # Saved only once an email has really gone through
  def update
    mail = MailService.current || MailService.new
    changes = params.expect(mail_service: %i[host port username password sender])
    # The page never shows the password, so an empty box keeps it. A different server or username needs its own.
    same = mail.persisted? && [changes[:host], changes[:username]].map { |value| value.to_s.strip } == [mail.host, mail.username]
    changes.delete(:password) if changes[:password].blank? && same
    mail.assign_attributes(changes.merge(url: request.base_url))
    return show_settings(mail:, status: :unprocessable_content) unless mail.valid?

    mail.deliver(Mailer.connected(mail, current_user.email))
    mail.save!
    redirect_to settings_path, notice: "Email is connected. We sent a test to #{current_user.email}."
  rescue MailService::Failed => error
    mail.errors.add(:base, problem(error))
    show_settings(mail:, status: :unprocessable_content)
  end

  def destroy
    MailService.current&.destroy!
    redirect_to settings_path, notice: 'Email is disconnected. Nothing is emailed now.'
  end

  private

  def problem(error)
    case error
    when MailService::Refused then 'The mail server didn’t accept that username and password. Gmail needs an app password, not your usual one.'
    when MailService::Unreachable then 'The mail server can’t be reached. Check its name and port, then try again.'
    else "The mail server wouldn’t send a test: #{error.message}"
    end
  end
end
