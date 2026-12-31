# Tells a board's Slack channel about a card someone added
class NewCardJob < SlackJob
  GONE = %w[channel_not_found is_archived not_in_channel].freeze

  def perform(card, by)
    slack = SlackService.current
    board = card.board
    return if slack.nil? || board.slack_channel.nil? || card.archived?

    slack.post(board.slack_channel, "#{SlackClient.escape(by)} added #{slack.link(card, card.title)} to #{SlackClient.escape("#{board.name}, in #{card.list.name}")}")
  rescue SlackClient::Rejected => error
    raise unless GONE.include?(error.message)

    board.update!(slack_channel: nil, slack_channel_name: nil) # Board settings then shows none, which is the truth
  end
end
