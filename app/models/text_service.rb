# The Twilio account this server texts from. There is one, set by whoever runs the server; without it nobody gets texts.
class TextService < ApplicationRecord
  encrypts :auth_token

  normalizes :account_sid, :auth_token, with: ->(value) { value.strip }
  normalizes :sender, with: ->(value) { value.start_with?('MG') ? value.strip : Phone.tidy(value) }

  # The first is part of an address and the second of a header, so nothing else gets in
  validates :account_sid, format: { with: /\AAC\h{32}\z/, message: 'starts with AC and has 34 characters' }
  validates :auth_token, format: { with: /\A\h{32}\z/, message: 'has 32 letters and numbers' }
  validates :sender, format: { with: /\A(\+[1-9]\d{7,14}|MG\h{32})\z/, message: 'is a Twilio number like +1 555 123 4567, or a messaging service that starts with MG' }

  def self.current = first

  def self.human_attribute_name(name, ...) = { 'account_sid' => 'Account SID', 'auth_token' => 'Auth token', 'sender' => 'Send from' }[name.to_s] || super

  delegate :check!, to: :client

  def text(to, body) = client.text(to, body, sender:)

  private

  def client
    TwilioClient.new(account_sid, auth_token)
  rescue ActiveRecord::Encryption::Errors::Base
    raise TwilioClient::Refused # the server's secret changed, so the token can't be read any more
  end
end
