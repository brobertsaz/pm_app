# Stands in for Twilio itself, so everything up to the network is really run
module FakeTwilio
  Answer = Data.define(:status, :body)

  def sent = @sent ||= []

  # Answers every request with this until told otherwise
  def twilio_answers(status = 201, body = { status: 'active' }) = @answer = Answer.new(status, body)

  def connect_twilio
    TextService.create!(account_sid: "AC#{'a' * 32}", auth_token: 'b' * 32, sender: '+15550001111')
  end

  def fake_twilio
    twilio_answers
    http = instance_double(Net::HTTP)
    allow(http).to receive(:request) do |request|
      sent << { path: request.path, auth: request['Authorization'], **URI.decode_www_form(request.body.to_s).to_h.symbolize_keys }
      Net::HTTPResponse::CODE_TO_OBJ.fetch(@answer.status.to_s).new('1.1', @answer.status.to_s, '').tap do |response|
        allow(response).to receive(:body).and_return(@answer.body.is_a?(String) ? @answer.body : @answer.body.to_json)
      end
    end
    allow(Net::HTTP).to receive(:start).and_call_original # the browser tests reach Chrome this way
    allow(Net::HTTP).to receive(:start).with('api.twilio.com', 443, any_args).and_yield(http)
  end

  def bodies = sent.pluck(:Body).compact
end
