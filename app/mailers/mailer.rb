# Everything Wobble emails, each as a designed page and as plain text. Send these with MailService#deliver.
class Mailer < ActionMailer::Base
  # The board colours in _tokens.scss, which mail apps can't read the way they are written there
  TINTS = { 'rose' => '#faa29f', 'orange' => '#fdbb7c', 'yellow' => '#f3df7e', 'green' => '#77e0ab', 'teal' => '#82d7e6', 'blue' => '#a0b5f5', 'violet' => '#d9a0e1' }.freeze

  helper_method :name

  def connected(service, to)
    write(to, "#{name} can send email", detail: 'This came through the mail server you just connected, so it works.', service:)
  end

  def reset(user, token)
    write(user.email, 'Choose a new password',
          detail: "Someone, probably you, asked for a new #{name} password.",
          action: ['Choose a password', edit_user_password_url(reset_password_token: token, **MailService.current.link_to_server)],
          note: "The link works for #{User.reset_password_within.in_hours.to_i} hours. If it wasn’t you, ignore this email and your password stays the same.")
  end

  # Something they asked to hear about. The first paragraph is the news, and the rest is what was said or is due.
  def notice(user, subject, body, card)
    server = MailService.current.link_to_server
    title, detail = body.split("\n\n", 2)
    write(user.email, subject.squish.truncate(150), title: title.delete_suffix(':'), detail:, board: card&.board, quote: card.present?,
                                                    action: card ? ['Open the card', board_url(card.board, card: card.id, **server)] : ['Open Today', today_url(**server)],
                                                    choices: account_url(**server))
  end

  def invite(board, to)
    owner = board.user.display_name
    write(to, "#{owner} invited you to #{board.name}".truncate(120), title: "#{owner} invited you to #{board.name}", board:,
                                                                     detail: "It’s a board on #{name}, where you can see what needs doing and who is on it.",
                                                                     action: ['Join the board', invite_url(board.invite_token, email: to, **MailService.current.link_to_server)],
                                                                     note: "The link works until #{I18n.l(board.invite_expires_at.in_time_zone.to_date, format: '%A, %B %-d')}. If you don’t know #{owner}, ignore this email.")
  end

  private

  def name = ApplicationController::NAME

  def write(to, subject, title: subject, detail: nil, quote: false, action: nil, note: nil, choices: nil, board: nil, service: MailService.current)
    @title = title
    @detail = detail
    @quote = quote
    @action = action
    @note = note
    @choices = choices
    @board = board
    @tint = TINTS.fetch(board&.color, TINTS['green'])
    mail(to:, subject:, from: email_address_with_name(service.sender, name), delivery_method: :smtp, delivery_method_options: service.smtp) do |format|
      format.text { render 'mailer/message' }
      format.html { render 'mailer/message' }
    end
  end
end
