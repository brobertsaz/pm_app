# Where a board's new cards are posted. Everyone in the channel can read them, so only the board's owner decides.
class BoardSlackChannelsController < ApplicationController
  # A name as Slack writes them, or the ID of a channel. Never a person's.
  CHANNEL = /\A(?:[[:lower:][:digit:]_-]{1,80}|[CG][A-Z0-9]{8,})\z/

  rate_limit to: 20, within: 1.hour, by: -> { current_user.id }, only: :update, with: -> { render json: { error: 'That’s a lot of tries. Wait an hour, then try again.' }, status: :too_many_requests }
  before_action { @board = live(current_user.owned_boards.find(params[:board_id])) }

  # Kept only once a first message is really there. Its answer has the channel's ID, which stays the same if it is renamed.
  def update
    slack = SlackService.current or raise ActiveRecord::RecordNotFound
    name = params.expect(:channel).strip.delete_prefix('#')
    return refuse('Enter a channel’s name, like #projects') unless name.match?(CHANNEL)

    answer = slack.post(name, "New cards on #{SlackClient.escape(@board.name)} will be posted here.")
    @board.update!(slack_channel: answer['channel'], slack_channel_name: name)
    render json: { channel: name }
  rescue SlackClient::Rejected
    refuse('Slack can’t post there. Check the name. For a private channel, invite the app to it and use the channel’s ID.')
  rescue SlackClient::Refused, SlackClient::Unavailable, SlackClient::NoAnswer
    refuse('Slack didn’t answer. Try again, and if it keeps happening, tell whoever runs this server.')
  end

  def destroy
    @board.update!(slack_channel: nil, slack_channel_name: nil)
    head :no_content
  end

  private

  def refuse(error) = render(json: { error: }, status: :unprocessable_content)
end
