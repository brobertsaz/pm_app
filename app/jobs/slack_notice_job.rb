# A direct message to whoever has their email address in Slack
class SlackNoticeJob < SlackJob
  def perform(user, body, card = nil)
    slack = SlackService.current or return
    person = slack.person(user.email) or return

    slack.post(person, [SlackClient.escape(body.truncate(3000)), (slack.link(card, 'Open the card') if card)].compact.join("\n"))
  end
end
