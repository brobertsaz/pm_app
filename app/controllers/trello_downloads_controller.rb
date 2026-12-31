class TrelloDownloadsController < ApplicationController
  rescue_from(TrelloClient::Refused) { reject("Trello didn't accept that key and token. Check that both were copied in full.") }
  rescue_from(TrelloClient::Missing, TrelloClient::Unavailable) { reject("Trello can't be reached right now. Try again in a minute.") }

  before_action { @board = live(current_user.boards.find(params[:board_id])) }

  def show = render(json: TrelloDownload.progress(@board))

  def create
    key, token = params.expect(:trello_key, :trello_token).map(&:strip)
    TrelloClient.new(key, token).check!
    TrelloDownload.start(@board, key, token)
    render json: TrelloDownload.progress(@board), status: :accepted
  end

  private

  def reject(error) = render(json: { error: }, status: :unprocessable_content)
end
