class TodayController < ApplicationController
  def show
    boards = current_user.boards.includes(:lists).order(:name)
    lists = boards.flat_map(&:lists).reject(&:archived?)
    names = lists.to_h { |list| [list.id, list.name] }
    board_ids = lists.to_h { |list| [list.id, list.board_id] }

    @props = {
      cards: current_user.cards.due.map do |card|
        { id: card.id, title: card.title, due_on: card.due_on, position: card.position,
          list_id: card.list_id, list: names[card.list_id], board_id: board_ids[card.list_id] }
      end,
      boards: boards.map do |board|
        # New cards go to the first list that isn't for finished ones; a board may not have one
        first = board.lists.reject { |list| list.archived? || list.done }.min_by(&:position)
        { id: board.id, name: board.name, color: board.color, done_list_id: board.done_list&.id, first_list: first&.as_props }
      end
    }
  end
end
