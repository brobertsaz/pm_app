require 'net/http'

# Sends texts with the server's own Twilio account
class TwilioClient
  class Refused < StandardError; end # the keys are wrong, or the account is closed
  class Unavailable < StandardError; end # worth another try later

  class NoAnswer < StandardError; end # it may or may not have been sent, so another try could text someone twice

  # Twilio understood, and won't send it
  class Rejected < StandardError
    OPTED_OUT = 21_610
    attr_reader :code

    def initialize(code, message)
      @code = code
      super(message)
    end
  end

  HOST = 'api.twilio.com'.freeze
  # Nothing was sent, so trying again can't text someone twice
  NEVER_LEFT = [SocketError, Errno::ECONNREFUSED, Errno::EHOSTUNREACH, Errno::ENETUNREACH, Net::OpenTimeout, OpenSSL::SSL::SSLError].freeze

  def initialize(account_sid, auth_token)
    @account_sid = account_sid
    @auth_token = auth_token
  end

  def check!
    account = request(Net::HTTP::Get.new("/2010-04-01/Accounts/#{@account_sid}.json"))
    raise Refused unless account['status'] == 'active'
  end

  # sender: a phone number, or a messaging service that picks one
  def text(to, body, sender:)
    post = Net::HTTP::Post.new("/2010-04-01/Accounts/#{@account_sid}/Messages.json")
    post.set_form_data('To' => to, 'Body' => body, (sender.start_with?('MG') ? 'MessagingServiceSid' : 'From') => sender)
    request(post)
  end

  private

  def request(request)
    request.basic_auth(@account_sid, @auth_token)
    response = Net::HTTP.start(HOST, 443, use_ssl: true, open_timeout: 10, read_timeout: 20, max_retries: 0) { |http| http.request(request) }
    case response
    when Net::HTTPSuccess then JSON.parse(response.body)
    when Net::HTTPUnauthorized, Net::HTTPForbidden, Net::HTTPNotFound then raise Refused
    when Net::HTTPTooManyRequests, Net::HTTPServerError then raise Unavailable
    else
      problem = JSON.parse(response.body)
      raise Rejected.new(problem['code'], problem['message'])
    end
  rescue *NEVER_LEFT
    raise Unavailable
  rescue SystemCallError, Timeout::Error, EOFError, Net::ProtocolError
    raise NoAnswer
  rescue JSON::ParserError
    raise Rejected.new(nil, 'Twilio sent an answer that made no sense')
  end
end
