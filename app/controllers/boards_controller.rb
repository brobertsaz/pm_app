class BoardsController < ApplicationController
  before_action :set_board, except: %i[index create destroy]

  def index
    open = current_user.cards.active.joins(:list).merge(List.active.where(done: false)).group('lists.board_id').count
    people = Membership.where(board: current_user.boards).group(:board_id).count
    @props = {
      boards: current_user.boards.order(:name).map { |b| { id: b.id, name: b.name, color: b.color, open: open.fetch(b.id, 0), people: people[b.id] } }
    }
  end

  def show
    # A link straight to a card brings its details along, so the dialog opens at full size
    linked = @board.cards.find_by(id: params[:card]) if params[:card]
    board = @board.as_props.merge(me: current_user.id, invite: (invite_props(@board) if @board.user_id == current_user.id))
    if board[:me] == @board.user_id
      board[:emails] = MailService.current.present?
      board[:slack] = { channel: @board.slack_channel_name } if SlackService.current
    end
    @props = { board:, linked: linked&.as_details }
    respond_to do |format|
      format.html
      format.json { render json: @props[:board] }
    end
  end

  def create
    board = current_user.owned_boards.create!(board_params)
    render json: { id: board.id }, status: :created
  end

  def update
    @board.update!(board_params)
    head :no_content
  end

  def destroy
    live(current_user.owned_boards.find(params[:id])).destroy!
    head :no_content
  end

  def archive
    render json: {
      lists: @board.lists.archived.order(archived_at: :desc).map { |l| { id: l.id, name: l.name, cards: l.cards.size } },
      cards: @board.cards.archived.order(archived_at: :desc).map { |c| { id: c.id, title: c.title } }
    }
  end

  def progress
    render json: Progress.new(@board).as_props
  end

  def export
    file = BoardExport.new(@board).to_file
    send_file_headers! filename: "#{@board.name} #{Date.current}.zip", type: 'application/zip'
    response.headers['Content-Length'] = file.size.to_s
    response.headers['Last-Modified'] = Time.current.httpdate # or Rack would read it all into memory to fingerprint it
    self.response_body = Enumerator.new do |out|
      while (chunk = file.read(1.megabyte)) do out << chunk end
    ensure
      file.close
    end
  end

  private

  def set_board = @board = live(current_user.boards.find(params[:id]))

  def board_params = params.expect(board: %i[name color uses_points target_on])
end
