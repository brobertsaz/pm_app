require 'net/http'

# Sends messages with the server's own Slack app. Nothing ever comes back from Slack but answers to these.
class SlackClient
  class Refused < StandardError; end # the token is wrong, or the app was removed
  class Unavailable < StandardError; end # worth another try later
  class NoAnswer < StandardError; end # it may or may not have been posted, so another try could say it twice

  # Slack understood, and won't do it. The message is its code, like channel_not_found.
  class Rejected < StandardError; end

  HOST = 'slack.com'.freeze
  BAD_TOKEN = %w[invalid_auth not_authed account_inactive token_revoked token_expired].freeze
  LATER = %w[ratelimited rate_limited service_unavailable].freeze
  UNSURE = %w[fatal_error internal_error request_timeout].freeze

  # What people type can't ping a channel or pass for a link once these are escaped
  def self.escape(text) = text.gsub('&', '&amp;').gsub('<', '&lt;').gsub('>', '&gt;')

  def initialize(token)
    @token = token
  end

  def check! = call('auth.test')

  # to: a channel's name or ID, or a person's ID. The text is Slack's own markup.
  def post(to, text)
    call('chat.postMessage', channel: to, text:, unfurl_links: false, unfurl_media: false)
  end

  def person(email)
    call('users.lookupByEmail', email:).dig('user', 'id')
  rescue Rejected => error
    raise unless error.message == 'users_not_found'
  end

  private

  def call(method, **params)
    request = Net::HTTP::Post.new("/api/#{method}", 'Authorization' => "Bearer #{@token}")
    request.set_form_data(params)
    response = Net::HTTP.start(HOST, 443, use_ssl: true, open_timeout: 10, read_timeout: 20, max_retries: 0) { |http| http.request(request) }
    raise Unavailable if response.is_a?(Net::HTTPTooManyRequests) || response.is_a?(Net::HTTPServerError)

    answer = JSON.parse(response.body)
    return answer if answer['ok']

    case answer['error']
    when *BAD_TOKEN then raise Refused
    when *LATER then raise Unavailable
    when *UNSURE then raise NoAnswer
    else raise Rejected, answer['error'].to_s
    end
  rescue *TwilioClient::NEVER_LEFT
    raise Unavailable
  rescue SystemCallError, Timeout::Error, EOFError, Net::ProtocolError
    raise NoAnswer
  rescue JSON::ParserError
    raise Rejected, 'an answer that made no sense'
  end
end
