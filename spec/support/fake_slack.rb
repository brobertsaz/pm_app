# Stands in for Slack itself, so everything up to the network is really run
module FakeSlack
  def slacked = @slacked ||= []
  def posts = slacked.select { |call| call[:method] == 'chat.postMessage' }.map { |call| call.slice(:channel, :text) }

  # Answers one method with this until told otherwise
  def slack_answers(method, status: 200, **body) = (@slack_answers ||= {})[method] = [status, body]
  def slack_refuses(method, error) = slack_answers(method, ok: false, error:)

  def connect_slack = SlackService.create!(token: 'xoxb-1-abc', team: 'Acme', url: 'http://boards.example.com')

  def fake_slack
    slack_answers('auth.test', ok: true, team: 'Acme')
    slack_answers('users.lookupByEmail', ok: true, user: { id: 'U1' })
    slack_answers('chat.postMessage', ok: true, channel: 'C012345678')
    http = instance_double(Net::HTTP)
    allow(http).to receive(:request) do |request|
      method = request.path.delete_prefix('/api/')
      slacked << { method:, auth: request['Authorization'], **URI.decode_www_form(request.body.to_s).to_h.symbolize_keys }
      status, body = @slack_answers.fetch(method)
      Net::HTTPResponse::CODE_TO_OBJ.fetch(status.to_s).new('1.1', status.to_s, '').tap { |response| allow(response).to receive(:body).and_return(body.to_json) }
    end
    allow(Net::HTTP).to receive(:start).with('slack.com', 443, any_args).and_yield(http)
  end
end

RSpec.configure { |config| config.include FakeSlack }
