class CardsController < ApplicationController
  before_action :set_card, except: :create

  def show
    render json: @card.as_details
  end

  def create
    list = List.active.where(board: current_user.boards).find(params[:list_id])
    live(list.board)
    card = list.add_card!(on_board(list.board, params.expect(card: [:title, :due_on, { person_ids: [] }])))
    notify_newcomers(card, [])
    NewCardJob.set(wait: 1.minute).perform_later(card, current_user.display_name) if card.board.slack_channel
    render json: card.as_front, status: :created
  end

  def update
    before = @card.person_ids
    @card.update!(on_board(@card.board, params.expect(card: [:title, :description, :due_on, :repeats, :points, { label_ids: [], person_ids: [] }])))
    notify_newcomers(@card, before)
    render json: @card.as_front
  end

  def move
    target = @card.board.lists.active.find(params.expect(:list_id))
    change = @card.move_to(target, params.expect(:position).to_i)
    render json: { card: @card.reload.as_front, added: change[:added]&.as_front, removed: change[:removed] }
  end

  def archive
    @card.archive!
    head :no_content
  end

  def restore
    @card.restore!
    head :no_content
  end

  # Permanent, so only for what is already archived
  def destroy
    Card.archived.find(@card.id).destroy!
    head :no_content
  end

  private

  # Leaves out labels and people that aren't on the card's board
  def on_board(board, attributes)
    attributes[:label_ids] = board.labels.where(id: attributes[:label_ids]).ids if attributes.key?(:label_ids)
    attributes[:person_ids] = board.people.where(id: attributes[:person_ids]).ids if attributes.key?(:person_ids)
    attributes
  end

  # A minute later, and only if they are still on it: people get clicked on by mistake
  def notify_newcomers(card, before)
    card.assignments.where.not(user_id: before + [current_user.id]).find_each do |assignment|
      AssignedJob.set(wait: 1.minute).perform_later(assignment, current_user.display_name)
    end
  end

  def set_card = @card = find_card(params[:id])
end
