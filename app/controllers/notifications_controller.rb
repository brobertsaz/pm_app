# What someone hears about, and how
class NotificationsController < ApplicationController
  # A way that can't reach them yet has no boxes to tick, so it keeps what was chosen before
  def update
    chosen = params.expect(notify: Notifiable::CHANNELS.to_h { |channel| [channel.to_sym, []] })
    changes = chosen.slice(*current_user.open_channels).to_h.transform_keys { |channel| "#{channel}_about" }
    current_user.update!(**changes.symbolize_keys, time_zone: Time.zone.tzinfo.name)
    return redirect_to account_path, notice: 'Saved.' unless current_user.slack_about.any? && missing_from_slack?

    redirect_to account_path, alert: "Saved, but nobody in Slack uses #{current_user.email}, so nothing will reach you there."
  end

  private

  def missing_from_slack?
    slack = SlackService.current
    slack && slack.person(current_user.email).nil?
  rescue SlackClient::Refused, SlackClient::Unavailable, SlackClient::NoAnswer, SlackClient::Rejected
    false # no telling, so nothing is said
  end
end
