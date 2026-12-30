class ListsController < ApplicationController
  before_action :set_list, except: :create

  def create
    board = current_user.boards.find(params[:board_id])
    list = board.with_lock { board.lists.create!(name: list_params[:name], position: board.lists.active.count) }
    render json: list.as_props.merge(cards: []), status: :created
  end

  def update
    @list.update!(name: list_params[:name]) if list_params.key?(:name)
    @list.board.move_list(@list, list_params[:position].to_i) if list_params.key?(:position)
    @list.board.finish_in(@list) if list_params[:done]
    head :no_content
  end

  def archive
    @list.archive!
    head :no_content
  end

  def restore
    @list.restore!
    head :no_content
  end

  # Permanent, so only for what is already archived
  def destroy
    current_user.lists.archived.find(@list.id).destroy!
    head :no_content
  end

  private

  def set_list = @list = current_user.lists.find(params[:id])

  def list_params = params.expect(list: %i[name position done])
end
