require 'net/smtp'

# The mail server this server sends through. There is one, set by whoever runs the server; without it nothing is emailed.
class MailService < ApplicationRecord
  class Failed < StandardError; end
  class Refused < Failed; end # the username or password is wrong
  class Unreachable < Failed; end # worth another try later
  class Rejected < Failed; end # it understood, and won't send this

  encrypts :password

  normalizes :host, :username, :password, :sender, with: ->(value) { value.strip }

  validates :host, format: { with: /\A[a-z0-9]([a-z0-9.-]*[a-z0-9])?\z/i, message: 'is a name like smtp.gmail.com' }
  validates :port, numericality: { only_integer: true, in: 1..65_535 }
  validates :username, :password, presence: true
  validates :sender, format: { with: URI::MailTo::EMAIL_REGEXP, message: 'is an email address' }

  def self.current = first

  def self.human_attribute_name(name, ...) = { 'host' => 'Mail server', 'sender' => 'Send from' }[name.to_s] || super

  # Where links in emails lead. Never taken from the request that asks for an email: anyone can put any address in one,
  # and a password reset would then lead there. Without a domain it is the address its owner saved these settings at.
  def link_to_server
    uri = URI(Rails.configuration.x.url || url)
    { protocol: uri.scheme, host: uri.host, port: uri.port }
  end

  def deliver(message)
    message.deliver_now
  rescue Net::SMTPAuthenticationError, ActiveRecord::Encryption::Errors::Base # or the server's secret changed, so the password can't be read
    raise Refused
  rescue Net::SMTPServerBusy, SocketError, SystemCallError, IOError, Timeout::Error, OpenSSL::SSL::SSLError
    raise Unreachable
  rescue Net::ProtocolError => error
    raise Rejected, error.message.squish
  end

  def smtp
    {
      address: host, port:, user_name: username, password:, domain: sender.split('@').last, open_timeout: 10, read_timeout: 20,
      # The password never goes over a network unencrypted
      **(if port == 465
           { tls: true, enable_starttls_auto: false }
         else
           { enable_starttls: %w[localhost 127.0.0.1].include?(host) ? :auto : :always }
         end)
    }
  end
end
