# Builds a board from the JSON file Trello makes under Share > Print, export, and share > Export as JSON.
class TrelloImport
  class InvalidFile < StandardError; end

  MAX_FILE_SIZE = 100.megabytes
  COLORS = {
    'red' => 'rose', 'pink' => 'rose', 'orange' => 'orange', 'yellow' => 'yellow', 'green' => 'green',
    'lime' => 'green', 'sky' => 'teal', 'blue' => 'blue', 'purple' => 'violet', 'black' => 'blue'
  }.freeze
  FINISHED = /\A\W*(done|completed?|finished)\W*\z/i

  # time_zone is the reader's own: Trello stores a due time in UTC, and the day it falls on depends on it
  def initialize(user, json, color: nil, time_zone: nil)
    @user = user
    @data = parse(json)
    @color = color.presence_in(ApplicationRecord::COLORS) || 'green'
    @zone = ActiveSupport::TimeZone[time_zone.to_s] || Time.zone
  end

  def save!
    Board.transaction do
      @board = @user.owned_boards.create!(name: clip(@data['name'], 80, 'Trello board'), color: @color, without_lists: true)
      add_labels
      add_lists
      add_cards
      @board.cards.update_all(entered_list_at: nil) # they got there some time before, and the file doesn't say when
      @board
    end
  end

  private

  def parse(json)
    data = JSON.parse(json)
    unless data.is_a?(Hash) && %w[lists cards].all? { |key| data[key].is_a?(Array) && data[key].all?(Hash) }
      raise InvalidFile, "That file isn't a Trello board export"
    end

    data
  rescue JSON::ParserError, EncodingError
    raise InvalidFile, "That file isn't a Trello board export"
  end

  def rows(key) = Array(@data[key])

  def add_labels
    @labels = rows('labels').to_h do |label|
      color = label['color'].to_s.split('_').first
      [label['id'], @board.labels.create!(name: clip(label['name'], 40, (color || 'Label').capitalize), color: COLORS.fetch(color, 'blue'))]
    end
  end

  def add_lists
    open, closed = rows('lists').sort_by { |list| list['pos'].to_f }.partition { |list| !list['closed'] }
    done = open.find { |list| list['name'].to_s.match?(FINISHED) }
    @lists = (open.each_with_index.to_a + closed.map { |list| [list, 0] }).to_h do |list, position|
      archived_at = Time.current if list['closed']
      [list['id'], @board.lists.create!(name: clip(list['name'], 80, 'List'), position:, archived_at:, done: list.equal?(done), color: COLORS[list['color'].to_s.split('_').first])]
    end
    # Ticking a card off in Today needs somewhere to put it
    @done = done ? @lists[done['id']] : @board.lists.create!(name: 'Done', position: open.size, done: true)
  end

  def add_cards
    @checklists = rows('checklists').group_by { |checklist| checklist['idCard'] }
    @comments = rows('actions').select { |action| action['type'] == 'commentCard' }.group_by { |action| action.dig('data', 'card', 'id') }
    @members = rows('members').to_h { |member| [member['id'], member['fullName'].presence || member['username']] }

    positions = Hash.new(0)
    rows('cards').sort_by { |card| card['pos'].to_f }.each do |source|
      list = list_for(source) or next
      position = source['closed'] ? 0 : positions[list]
      positions[list] += 1 unless source['closed']
      add_card(source, list, position)
    end
  end

  # Here a card is finished by being on the Done list, so one ticked complete elsewhere on the board moves there
  def list_for(source)
    list = @lists[source['idList']]
    list && source['dueComplete'] && !source['closed'] && !list.archived? ? @done : list
  end

  def add_card(source, list, position)
    comments = @comments.fetch(source['id'], [])
    card = list.cards.create!(
      title: clip(source['name'], 500, 'Untitled'),
      description: description(source, comments.size),
      due_on: time(source['due'])&.to_date,
      archived_at: (time(source['dateClosed'] || source['dateLastActivity']) || Time.current if source['closed']),
      created_at: created_at(source['id']),
      trello_link: source['shortLink'].to_s[/\A\w+\z/],
      position:
    )
    card.labels = @labels.values_at(*source['idLabels']).compact.uniq
    add_checklist_items(card, @checklists.fetch(source['id'], []))
    comments.each do |action|
      comment = Comment.from_trello(action, @user)
      card.comments << comment if comment.body.present?
    end
  end

  # A card has one checklist here, so when it had several each step says which it came from
  def add_checklist_items(card, checklists)
    checklists.sort_by { |checklist| checklist['pos'].to_f }.each do |checklist|
      Array(checklist['checkItems']).sort_by { |item| item['pos'].to_f }.each do |item|
        title = item['name'].presence || 'Untitled'
        title = "#{checklist['name']}: #{title}" if checklists.many?
        card.checklist_items.create!(title:, done: item['state'] == 'complete', due_on: time(item['due'])&.to_date)
      end
    end
  end

  # What has no place of its own here, or isn't in the file, is written under the description
  def description(source, comments_found)
    people = Array(source['idMembers']).filter_map { |id| @members[id] }
    attachments = Array(source['attachments'])
    comments = source.dig('badges', 'comments').to_i
    notes = []
    notes << "Full title: #{source['name']}" if source['name'].to_s.strip.length > 500
    notes << "People: #{people.join(', ')}" if people.any?
    notes << "Comments: #{comments_found} of #{comments} were in the export" if comments > comments_found
    notes << "Attachments:\n#{attachments.map { |a| "#{a['name']}: #{a['url']}" }.join("\n")}" if attachments.any?
    return source['desc'].to_s if notes.empty?

    [source['desc'].presence, ['From Trello', source['shortUrl'], *notes].compact.join("\n")].compact.join("\n\n")
  end

  # The first 8 characters of a Trello id are the time it was made
  def created_at(id) = id.to_s.match?(/\A\h{24}\z/) ? Time.zone.at(id[0, 8].hex) : Time.current

  def time(value) = value.presence && @zone.parse(value)

  def clip(text, limit, fallback) = (text.to_s.strip.presence || fallback).truncate(limit)
end
