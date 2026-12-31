# Tells everyone looking at a board that it changed. It never says what: each page asks for the board again,
# so what people may see is only ever decided in one place.
class BoardChannel < ApplicationCable::Channel
  def subscribed
    board = current_user.boards.find_by(id: params[:id])
    board ? stream_for(board) : reject
  end

  # tab: the page that made the change, which already shows it
  def self.changed(board, tab: nil) = broadcast_to(board, { tab: })
end
