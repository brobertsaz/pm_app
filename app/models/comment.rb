class Comment < ApplicationRecord
  belongs_to :card, touch: true
  belongs_to :user

  validates :body, presence: true

  # A comment as Trello describes it, credited to whoever wrote it there
  def self.from_trello(action, user)
    new(user:, body: action.dig('data', 'text'), created_at: action['date'],
        author_name: action.dig('memberCreator', 'fullName').presence || 'Someone on Trello')
  end

  def author = author_name || user.display_name

  # People on the board it names, like @Max Smith. The longest name wins, so that isn't also @Max.
  def mentioned
    left = body.dup
    card.board.people.group_by { |person| person.display_name.downcase }.sort_by { |name, _| -name.length }.flat_map do |name, people|
      left.gsub!(/(?<![[:word:]])@#{Regexp.escape(name)}(?![[:word:]])/i, ' ') ? people : []
    end
  end

  def as_props = { id:, body:, author:, user_id:, created_at: }
end
