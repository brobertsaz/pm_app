# The Slack app this server posts through. There is one, set by whoever runs the server; without it nothing goes to Slack.
class SlackService < ApplicationRecord
  SCOPES = %w[chat:write chat:write.public users:read users:read.email].freeze

  encrypts :token
  normalizes :token, with: ->(value) { value.strip }
  # It is part of a header, so nothing else gets in
  validates :token, format: { with: /\Axoxb-[\w-]+\z/, message: 'starts with xoxb-' }

  def self.current = first

  # Opens Slack's page for making an app with everything filled in
  def self.new_app_url
    name = ApplicationController::NAME
    manifest = { display_information: { name: }, features: { bot_user: { display_name: name } }, oauth_config: { scopes: { bot: SCOPES } } }
    "https://api.slack.com/apps?#{{ new_app: 1, manifest_json: manifest.to_json }.to_query}"
  end

  # Looking someone up shows that it was given permission to, which the first call doesn't
  def check!(email)
    self.team = client.check!['team']
    client.person(email)
  end

  def person(email) = client.person(email)

  def post(to, text) = client.post(to, text)

  # Without a domain, links lead to the address its owner connected Slack at
  def link(card, text) = "<#{Rails.configuration.x.url || url}/boards/#{card.list.board_id}?card=#{card.id}|#{SlackClient.escape(text)}>"

  private

  def client
    SlackClient.new(token)
  rescue ActiveRecord::Encryption::Errors::Base
    raise SlackClient::Refused # the server's secret changed, so the token can't be read any more
  end
end
