class ApplicationController < ActionController::Base
  # A stand-in name: change it here, in public/*.html, in site/ and in the pictures
  NAME = 'Wobble'.freeze
  helper_method :product_name

  before_action :authenticate_user!
  around_action :use_reader_time_zone
  after_action :tell_others, unless: -> { request.get? || request.head? }

  rescue_from ActiveRecord::RecordInvalid do |error|
    render json: { error: error.record.errors.full_messages.to_sentence }, status: :unprocessable_content
  end

  private

  def product_name = NAME

  # Set by the page. Without it, "today" would be the server's, which can already be tomorrow.
  def use_reader_time_zone(&) = Time.use_zone(ActiveSupport::TimeZone[cookies[:time_zone].to_s] || Time.zone, &)

  # These pages have several forms, and a mistake in one shows the page again with it
  def show_account(phone: current_user.phone, access_token: AccessToken.new, status: :ok)
    @phone = phone
    @access_token = access_token
    render 'accounts/show', status:
  end

  def show_settings(service: TextService.current, mail: MailService.current, slack: SlackService.current, status: :ok)
    @service = service
    @mail = mail
    @slack = slack
    render 'settings/show', status:
  end

  # Only ever for the board's owner
  def invite_props(board)
    { url: invite_url(board.invite_token), until: board.invite_expires_at } if board.invite_expires_at&.future?
  end

  # Everything is looked up through the boards the signed-in user is on, so anything else is simply not found
  def find_card(id) = current_user.cards.find(id).tap { |card| live(card.board) }

  # Marks a board this request is about to change, so the others looking at it hear about it
  def live(board)
    (@live ||= []) << board
    board
  end

  # After taking someone off a board: their pages connect again, but not to that board
  def hang_up_on(person) = ActionCable.server.remote_connections.where(current_user: person).disconnect

  def tell_others
    @live&.each { |board| BoardChannel.changed(board, tab: request.headers['X-Tab']) } if response.status < 400
  end
end
