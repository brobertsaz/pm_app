class FilesController < ApplicationController
  include ActiveStorage::SetCurrent

  # Goes through here rather than a permanent blob link, so only people on the board can open a file
  def show
    redirect_to find_file.url(disposition: params[:inline] ? :inline : :attachment), allow_other_host: true
  end

  def create
    card = find_card(params[:card_id])
    upload = params.expect(:file)
    if upload.size > Card::MAX_FILE_SIZE
      return render json: { error: 'Files can be up to 25 MB' }, status: :unprocessable_content
    end

    card.files.attach(upload)
    render json: card.as_details[:file_list].last, status: :created
  end

  def destroy
    find_file.purge
    head :no_content
  end

  private

  def find_file
    ActiveStorage::Attachment.where(record_type: 'Card', record_id: current_user.cards.select(:id)).find(params[:id]).tap { |file| live(file.record.board) }
  end
end
