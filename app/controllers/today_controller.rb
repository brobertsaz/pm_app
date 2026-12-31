class TodayController < ApplicationController
  def show
    boards = current_user.boards.includes(:lists).order(:name)
    lists = boards.flat_map(&:lists).reject(&:archived?)
    names = lists.to_h { |list| [list.id, list.name] }
    board_ids = lists.to_h { |list| [list.id, list.board_id] }

    shared = Membership.where(board: boards).group(:board_id).having('COUNT(*) > 1').count.keys.to_set
    # On a board nobody else uses, everything is theirs
    mine = ->(card) { shared.exclude?(board_ids[card.list_id]) || card.people.include?(current_user) }

    due = current_user.cards.due.includes(:people).to_a
    waiting = CardBlock.unfinished.where(card: due).group(:card_id).count
    steps = ChecklistItem.due.where(card: current_user.cards).includes(card: :people)

    @props = {
      cards: due.map do |card|
        { id: card.id, title: card.title, due_on: card.due_on, position: card.position, repeats: card.repeats, waiting: waiting[card.id], mine: mine[card],
          list_id: card.list_id, list: names[card.list_id], board_id: board_ids[card.list_id] }
      end,
      steps: steps.map { |s| { id: s.id, title: s.title, due_on: s.due_on, card_id: s.card_id, card: s.card.title, board_id: board_ids[s.card.list_id], mine: mine[s.card] } },
      me: current_user.id,
      boards: boards.map do |board|
        # New cards go to the first list that isn't for finished ones; a board may not have one
        first = board.lists.reject { |list| list.archived? || list.done }.min_by(&:position)
        { id: board.id, name: board.name, color: board.color, shared: shared.include?(board.id), done_list_id: board.done_list&.id, first_list: first&.as_props }
      end
    }
  end
end
