RSpec.describe TrelloClient do
  subject(:client) { described_class.new('key', 'token') }

  let(:requests) { [] }
  let(:answers) { [] }

  # Each answer is a status with a body or a place to go, or an error to raise
  before do
    allow(client).to receive(:sleep)
    http = instance_double(Net::HTTP)
    allow(http).to receive(:request) do |request, &block|
      status, body = answers.size > 1 ? answers.shift : answers.first
      raise status if status.is_a?(Class)

      requests << { host: request.uri.host, path: request.path, auth: request['Authorization'] }
      response = Net::HTTPResponse::CODE_TO_OBJ.fetch(status.to_s).new('1.1', status.to_s, '')
      response['location'] = body if status == 302
      allow(response).to receive(:body).and_return(body)
      allow(response).to receive(:read_body).and_yield(body)
      block.call(response)
    end
    allow(Net::HTTP).to receive(:start).and_yield(http)
  end

  it 'will not put anything but a plain key and token in a header' do
    ['', nil, "a\r\nX: y", 'a"b', 'a' * 201].each { |bad| expect { described_class.new(bad, 'token') }.to raise_error(described_class::Refused) }
  end

  it 'signs in to Trello, but not to where a file is kept' do
    answers.push([302, 'https://files.example.com/a.png'], [200, 'picture'])
    client.download('c1', 'f1', 'a b.png') { |file| expect(file.read).to eq 'picture' }
    expect(requests).to eq [
      { host: 'api.trello.com', path: '/1/cards/c1/attachments/f1/download/a%20b.png', auth: 'OAuth oauth_consumer_key="key", oauth_token="token"' },
      { host: 'files.example.com', path: '/a.png', auth: nil }
    ]
  end

  it 'follows only so far, and only over HTTPS' do
    answers.push([302, 'https://files.example.com/a.png'])
    expect { client.check! }.to raise_error(described_class::Missing)
    expect(requests.size).to eq 4
    answers.replace([[302, 'http://files.example.com/a.png']])
    expect { client.check! }.to raise_error(described_class::Missing)
    expect(requests.size).to eq 5
  end

  it 'waits and tries again when Trello is busy or the network drops' do
    answers.push([429, ''], [500, ''], [Errno::ECONNRESET], [200, '{"id":"me"}'])
    expect(client.check!).to eq('id' => 'me')
    expect(client).to have_received(:sleep).exactly(3).times
    answers.replace([[503, '']])
    expect { client.card('abc') }.to raise_error(described_class::Unavailable)
  end

  it 'tells a bad token from a card this person can’t see' do
    { [401, 'invalid token'] => described_class::Refused, [401, 'unauthorized card permission requested'] => described_class::Missing, [404, ''] => described_class::Missing }.each do |answer, error|
      answers.replace([answer])
      expect { client.card('abc') }.to raise_error(error)
    end
  end

  it 'stops reading a file that is too big' do
    stub_const('Card::MAX_FILE_SIZE', 5)
    answers.push([200, 'too much'])
    expect { client.download('c', 'f', 'a') { raise 'was yielded' } }.to raise_error(described_class::Missing)
  end
end
