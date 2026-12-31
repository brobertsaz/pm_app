require 'zip'

# Everything on a board in one zip: the data as JSON, the cards as a spreadsheet, and the files themselves
class BoardExport
  COLUMNS = ['Title', 'List', 'Due', 'Repeats', 'Labels', 'People', 'Description', 'Checklist', 'Comments', 'Files', 'Archived', 'Created', 'Points'].freeze

  def initialize(board)
    @board = board
    @cards = board.cards.includes(:list, :labels, :people, :checklist_items, :blockers, :past_estimates, comments: :user, files_attachments: :blob).order(:id).to_a
  end

  # An open temporary file that is already off the disk's listing, so it is gone once it has been sent
  def to_file
    file = Tempfile.create(binmode: true)
    File.unlink(file.path)
    Zip::OutputStream.write_buffer(file) do |zip|
      zip.put_next_entry('board.json')
      zip.write JSON.pretty_generate(as_json)
      zip.put_next_entry('cards.csv')
      zip.write csv
      @cards.each { |card| card.files.each { |attachment| add_file(zip, card, attachment) } }
    end
    file.rewind
    file
  end

  private

  def add_file(zip, card, attachment)
    # Pictures don't shrink, so they are stored as they are
    zip.put_next_entry(path(card, attachment), nil, nil, Zip::Entry::STORED)
    attachment.blob.download { |chunk| zip.write(chunk) }
  end

  def path(card, attachment) = "files/#{card.id}/#{attachment.id}-#{attachment.filename.sanitized}"

  def as_json
    {
      name: @board.name, color: @board.color, uses_points: @board.uses_points, target_on: @board.target_on, target_set_at: @board.target_set_at,
      labels: @board.labels.map { |label| { name: label.name, color: label.color } },
      lists: @board.lists.order(:position).map { |l| { id: l.id, name: l.name, color: l.color, done: l.done, archived_at: l.archived_at } },
      cards: @cards.map do |card|
        {
          id: card.id, list_id: card.list_id, position: card.position, title: card.title, description: card.description,
          due_on: card.due_on, repeats: card.repeats, archived_at: card.archived_at, created_at: card.created_at,
          entered_list_at: card.entered_list_at, points: card.points,
          past_points: card.past_estimates.sort_by(&:created_at).map { |e| { points: e.points, until: e.created_at } },
          labels: card.labels.map(&:name), people: card.people.map(&:display_name), waiting_on: card.blockers.map(&:id),
          checklist: card.checklist_items.sort_by(&:id).map { |i| { title: i.title, done: i.done, due_on: i.due_on } },
          comments: card.comments.sort_by(&:created_at).map { |c| { author: c.author, body: c.body, created_at: c.created_at } },
          files: card.files.map { |f| path(card, f) }
        }
      end
    }
  end

  def csv
    rows = @cards.map do |card|
      [card.title, card.list.name, card.due_on, card.repeats, card.labels.map(&:name).join(', '), card.people.map(&:display_name).join(', '), card.description,
       "#{card.checklist_items.count(&:done)}/#{card.checklist_items.size}",
       card.comments.sort_by(&:created_at).map { |c| "#{c.author}: #{c.body}" }.join("\n"),
       card.files.map { |f| path(card, f) }.join("\n"), card.archived? || card.list.archived? ? 'Yes' : 'No', card.created_at.to_date, card.points]
    end
    "\uFEFF" + [COLUMNS, *rows].map { |row| row.map { |value| cell(value) }.join(',') }.join("\r\n") # the mark tells Excel it is UTF-8
  end

  # A leading = + - or @ would run as a formula in a spreadsheet
  def cell(value) = %("#{value.to_s.sub(/\A(?=[=+\-@])/, "'").gsub('"', '""')}")
end
