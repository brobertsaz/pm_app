class NoticeEmailJob < EmailJob
  def perform(user, subject, body, card = nil)
    MailService.current&.then { |mail| mail.deliver(Mailer.notice(user, subject, body, card)) }
  end
end
