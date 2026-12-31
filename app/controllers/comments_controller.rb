class CommentsController < ApplicationController
  def create
    comment = find_card(params[:card_id]).comments.create!(params.expect(comment: [:body]).merge(user: current_user))
    CommentTextJob.perform_later(comment)
    render json: comment.as_props, status: :created
  end

  def destroy
    current_user.comments.find(params[:id]).tap { |comment| live(comment.card.board) }.destroy!
    head :no_content
  end
end
