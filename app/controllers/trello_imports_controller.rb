class TrelloImportsController < ApplicationController
  rescue_from(TrelloImport::InvalidFile) { |error| reject(error.message) }

  def create
    upload = params.expect(:file)
    return reject('Choose a Trello export file') unless upload.respond_to?(:read)
    return reject('Trello exports can be up to 100 MB') if upload.size > TrelloImport::MAX_FILE_SIZE

    json = upload.read.force_encoding(Encoding::UTF_8)
    board = TrelloImport.new(current_user, json, color: params[:color], time_zone: params[:time_zone]).save!
    render json: { id: board.id }, status: :created
  end

  private

  def reject(error) = render(json: { error: }, status: :unprocessable_content)
end
