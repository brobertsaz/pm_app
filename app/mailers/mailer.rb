# Everything Wobble emails, in plain text. Send these with MailService#deliver.
class Mailer < ActionMailer::Base
  def connected(service, to)
    write(to, "#{name} can send email", 'This came through the mail server you just connected, so it works.', service:)
  end

  def reset(user, token)
    write(user.email, 'Choose a new password', <<~TEXT)
      Someone, probably you, asked for a new #{name} password. Choose one here:

      #{edit_user_password_url(reset_password_token: token, **MailService.current.link_to_server)}

      The link works for #{User.reset_password_within.in_hours.to_i} hours. If it wasn’t you, ignore this email and your password stays the same.
    TEXT
  end

  # Something they asked to hear about
  def notice(user, subject, body, card)
    server = MailService.current.link_to_server
    write(user.email, subject.squish.truncate(150), <<~TEXT)
      #{body}

      #{card ? board_url(card.board, card: card.id, **server) : today_url(**server)}

      --
      Choose what #{name} emails you about: #{settings_url(**server)}
    TEXT
  end

  def invite(board, to)
    owner = board.user.display_name
    write(to, "#{owner} invited you to #{board.name}".truncate(120), <<~TEXT)
      #{owner} invited you to the board “#{board.name}” on #{name}. Join it here:

      #{invite_url(board.invite_token, **MailService.current.link_to_server)}

      The link works until #{I18n.l(board.invite_expires_at.in_time_zone.to_date, format: '%A, %B %-d')}. If you don’t know #{owner}, ignore this email.
    TEXT
  end

  private

  def name = ApplicationController::NAME

  def write(to, subject, body, service: MailService.current)
    mail(to:, subject:, body:, from: email_address_with_name(service.sender, name), delivery_method: :smtp, delivery_method_options: service.smtp)
  end
end
