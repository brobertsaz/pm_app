# The server's Slack app, for whoever runs it
class SlackServicesController < ApplicationController
  before_action { raise ActiveRecord::RecordNotFound unless current_user.admin? }

  def update
    slack = SlackService.current || SlackService.new
    slack.assign_attributes(params.expect(slack_service: [:token]).merge(url: request.base_url))
    return show_settings(slack:, status: :unprocessable_content) unless slack.valid?

    slack.check!(current_user.email)
    slack.save!
    redirect_to settings_path, notice: "Slack is connected to #{slack.team}. Choose what to hear about under Account."
  rescue SlackClient::Refused, SlackClient::Rejected => error
    slack.errors.add(:base, error.message == 'missing_scope' ? 'That app is missing a permission. Make it again with the link below.' : 'Slack didn’t accept that token. Copy it again.')
    show_settings(slack:, status: :unprocessable_content)
  rescue SlackClient::Unavailable, SlackClient::NoAnswer
    slack.errors.add(:base, 'Slack can’t be reached right now. Try again in a minute.')
    show_settings(slack:, status: :unprocessable_content)
  end

  def destroy
    SlackService.current&.destroy!
    redirect_to settings_path, notice: 'Slack is disconnected. Nothing goes there now.'
  end
end
