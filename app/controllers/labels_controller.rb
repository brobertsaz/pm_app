class LabelsController < ApplicationController
  def create
    label = live(current_user.boards.find(params[:board_id])).labels.create!(label_params)
    render json: label.as_props, status: :created
  end

  def update
    label = find_label
    label.update!(label_params)
    render json: label.as_props
  end

  def destroy
    find_label.destroy!
    head :no_content
  end

  private

  def find_label = Label.where(board: current_user.boards).find(params[:id]).tap { |label| live(label.board) }

  def label_params = params.expect(label: %i[name color])
end
