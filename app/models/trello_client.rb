require 'net/http'

# Reads from Trello with the reader's own key and token
class TrelloClient
  class Refused < StandardError; end # the key or token is wrong, expired or revoked
  class Missing < StandardError; end # gone from Trello, not visible to this person, or too big
  class Unavailable < StandardError; end

  HOST = 'api.trello.com'.freeze
  RETRIES = 4
  NETWORK_ERRORS = [SocketError, SystemCallError, Timeout::Error, OpenSSL::SSL::SSLError, EOFError, Net::ProtocolError].freeze

  def initialize(key, token)
    # Anything else could add to the header they are sent in
    raise Refused unless [key, token].all? { |value| value.to_s.match?(/\A\w{1,200}\z/) }

    @authorization = %(OAuth oauth_consumer_key="#{key}", oauth_token="#{token}")
  end

  def check! = json('/1/members/me?fields=id')

  def card(link)
    json("/1/cards/#{link}?fields=id&attachments=true&actions=commentCard&actions_limit=1000")
  end

  # Yields a temporary file
  def download(card_id, attachment_id, name)
    Tempfile.create(binmode: true) do |file|
      get(URI("https://#{HOST}/1/cards/#{card_id}/attachments/#{attachment_id}/download/#{ERB::Util.url_encode(name)}"), file)
      file.rewind
      yield file
    end
  end

  private

  def json(path) = JSON.parse(get(URI("https://#{HOST}#{path}"), StringIO.new).string)

  def get(uri, into)
    attempts = 0
    begin
      into.truncate(0)
      into.rewind
      follow(uri, into)
    rescue Unavailable, *NETWORK_ERRORS
      raise Unavailable if (attempts += 1) > RETRIES

      sleep 5 * attempts # Trello counts requests in 10 second windows
      retry
    end
  end

  def follow(uri, into, redirects = 3)
    target = nil
    Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 10, read_timeout: 30) do |http|
      request = Net::HTTP::Get.new(uri)
      request['Authorization'] = @authorization if uri.host == HOST # files are kept on another host, which needs no sign-in
      http.request(request) do |response|
        case response
        when Net::HTTPSuccess then copy(response, into)
        when Net::HTTPRedirection then target = URI.join(uri, response['location'])
        when Net::HTTPTooManyRequests, Net::HTTPServerError then raise Unavailable
        when Net::HTTPUnauthorized then raise response.body.match?(/invalid|expired/i) ? Refused : Missing
        else raise Missing
        end
      end
    end
    return into unless target
    raise Missing if redirects.zero? || target.scheme != 'https'

    follow(target, into, redirects - 1)
  end

  def copy(response, into)
    response.read_body do |chunk|
      into.write(chunk)
      raise Missing if into.pos > Card::MAX_FILE_SIZE
    end
  end
end
