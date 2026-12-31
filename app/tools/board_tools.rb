# What an AI tool can ask for. Everything is looked up through the user's own boards, as on the pages.
module BoardTools
  LIMIT = 50

  def self.tool(name, description, properties = {}, required: properties.keys)
    schema = { properties:, required: required.map(&:to_s).presence, additionalProperties: false }.compact
    MCP::Tool.define(name:, description:, input_schema: schema, annotations: { read_only_hint: true, destructive_hint: false, idempotent_hint: true, open_world_hint: false }) do |server_context:, **arguments|
      answer = yield(server_context[:user], server_context[:url], **arguments)
      MCP::Tool::Response.new([{ type: 'text', text: answer.to_json }])
    rescue ActiveRecord::RecordNotFound
      MCP::Tool::Response.new([{ type: 'text', text: 'Not found, or not on a board you can see.' }], error: true)
    end
  end

  # A card in a list of cards, without what is empty
  def self.brief(card, url)
    {
      id: card.id, title: card.title, due_on: card.due_on, repeats: card.repeats, points: (card.points if card.list.board.uses_points),
      labels: card.labels.map { |label| label.name.presence || label.color }, people: card.people.map(&:display_name),
      checklist: ("#{card.checklist_items.count(&:done)} of #{card.checklist_items.size} done" if card.checklist_items.any?),
      url: "#{url}/boards/#{card.list.board_id}?card=#{card.id}"
    }.compact_blank
  end

  # The same, for cards from more than one board
  def self.placed(card, url)
    brief(card, url).merge(board: card.list.board.name, list: card.list.name, finished: card.list.done, archived: card.archived? || card.list.archived?)
  end

  FRONT = [:labels, :people, :checklist_items, { list: :board }].freeze

  ALL = [
    tool('list_boards', 'The boards this person can use, with how many unfinished cards each has.') do |user, url|
      open = user.cards.unfinished.group('lists.board_id').count
      user.boards.order(:name, :id).map { |board| { id: board.id, name: board.name, unfinished_cards: open.fetch(board.id, 0), url: "#{url}/boards/#{board.id}" } }
    end,

    tool('get_board', "A board's lists and the cards in them, in order. Shows the first #{LIMIT} cards of each list; give list_id for all of one list.",
         { board_id: { type: 'integer' }, list_id: { type: 'integer' } }, required: %i[board_id]) do |user, url, board_id:, list_id: nil|
      board = user.boards.find(board_id)
      lists = board.lists.active.order(:position, :id)
      lists = [lists.find(list_id)] if list_id
      {
        id: board.id, name: board.name, people: board.people.map(&:display_name).sort,
        lists: lists.map do |list|
          cards = list.cards.active.order(:position, :id)
          { id: list.id, name: list.name, finished: list.done, card_count: cards.count,
            cards: (list_id ? cards : cards.limit(LIMIT)).includes(FRONT).map { |card| brief(card, url) } }
        end
      }
    end,

    tool('get_progress', 'Whether a board is on track: total, finished and remaining work (in points, or in cards when uses_points is false), the estimated finish date (finish_on) against the target (target_on), and what was added since the target was set. The estimate assumes the pace of the last four weeks; before estimate_from there is too little history for one.',
         { board_id: { type: 'integer' } }) do |user, url, board_id:|
      board = user.boards.find(board_id)
      { board: board.name, url: "#{url}/boards/#{board.id}", **Progress.new(board).as_props.except(:days) }
    end,

    tool('search_cards', "Cards with every given word in the title, description, comments, checklist or file names, on all boards. Includes finished and archived cards. At most #{LIMIT}.",
         { query: { type: 'string', pattern: '\S' } }) do |user, url, query:|
      user.cards.matching(query.split.uniq).includes(FRONT).limit(LIMIT).map { |card| placed(card, url) }
    end,

    tool('get_card', 'Everything on one card: description, checklist, comments (newest first), what it is waiting for and file names.',
         { card_id: { type: 'integer' } }) do |user, url, card_id:|
      card = user.cards.find(card_id)
      placed(card, url).merge(
        description: card.description,
        checklist: card.checklist_items.sort_by(&:id).map { |item| { title: item.title, done: item.done, due_on: item.due_on }.compact },
        waiting_for: card.blockers.includes(:list).order(:id).map { |blocker| { id: blocker.id, title: blocker.title, finished: blocker.list.done } },
        comments: card.comments.includes(:user).order(created_at: :desc).map { |comment| { author: comment.author, at: comment.created_at, body: comment.body } },
        files: card.files.map { |file| file.filename.to_s },
        created_at: card.created_at, updated_at: card.updated_at
      )
    end,

    tool('my_cards', "This person's own unfinished cards, soonest due first: those they are on, and all on boards nobody else uses. Shows the first #{LIMIT}.") do |user, url|
      cards = user.own_cards.unfinished
      { card_count: cards.count, cards: cards.order(:due_on, :id).includes(FRONT).limit(LIMIT).map { |card| placed(card, url) } }
    end
  ].freeze
end
