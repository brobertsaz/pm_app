# The owner's switch for a board's invite link
class BoardInvitesController < ApplicationController
  rate_limit to: 20, within: 1.hour, by: -> { current_user.id }, only: :email, with: -> { render json: { error: 'That’s a lot of invites. Wait an hour, or copy the link and send it yourself.' }, status: :too_many_requests }
  before_action { @board = live(current_user.owned_boards.find(params[:board_id])) }

  def create
    @board.open_invite!
    render json: invite_props(@board), status: :created
  end

  # Sent while they wait, so they hear at once when it didn't work
  def email
    mail = MailService.current or raise ActiveRecord::RecordNotFound
    to = params.expect(:email).strip
    return render json: { error: 'Enter an email address, like name@example.com' }, status: :unprocessable_content unless to.match?(URI::MailTo::EMAIL_REGEXP)

    opened = !@board.invite_open?
    @board.open_invite! if opened
    mail.deliver(Mailer.invite(@board, to))
    render json: invite_props(@board), status: :created
  rescue MailService::Failed => error
    @board.close_invite! if opened
    logger.error "An invite couldn't be emailed: #{error.class.name.demodulize} #{error.message}"
    render json: { error: 'That couldn’t be sent. Check the address, and if it keeps happening, tell whoever runs this server.' }, status: :unprocessable_content
  end

  def destroy
    @board.close_invite!
    head :no_content
  end
end
