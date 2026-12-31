class CalendarController < ApplicationController
  def show
    first = params[:month].to_s.match?(/\A\d{4}-(0[1-9]|1[0-2])\z/) ? Date.parse("#{params[:month]}-01") : Date.current.beginning_of_month
    days = first.beginning_of_week(:sunday)..first.end_of_month.end_of_week(:sunday)
    boards = current_user.boards.order(:name)
    # Finished cards stay on their day
    cards = current_user.cards.on_board.where(due_on: days).includes(:list).order(:position, :id)
    steps = ChecklistItem.where(due_on: days).joins(:card).merge(current_user.cards.on_board).includes(card: :list).order(:id)

    @props = {
      month: first, from: days.first, to: days.last,
      items: cards.map { |c| { kind: 'card', id: c.id, card_id: c.id, title: c.title, due_on: c.due_on, done: c.list.done, board_id: c.list.board_id } } +
             steps.map { |s| { kind: 'step', id: s.id, card_id: s.card_id, title: s.title, card: s.card.title, due_on: s.due_on, done: s.done || s.card.list.done, board_id: s.card.list.board_id } },
      boards: boards.map { |b| { id: b.id, name: b.name, color: b.color } }
    }
  end
end
