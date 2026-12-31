RSpec.describe 'Slack' do
  let!(:owner) { User.create!(email: 'owner@example.com', password: 'password', name: 'Olive') }
  let!(:member) { User.create!(email: 'member@example.com', password: 'password', name: 'Max') }
  let(:board) { owner.owned_boards.create!(name: 'R&D').tap { |board| board.add_person!(member) } }
  let(:todo) { board.lists.order(:position).first }

  before do
    Rails.cache.clear
    fake_slack
  end

  def page = Nokogiri::HTML(response.body).at('main').text.squish
  def deliver = 2.times { perform_enqueued_jobs }

  describe 'connecting' do
    def connect(token = 'xoxb-1-abc') = patch('/slack_service', params: { slack_service: { token: } })

    it 'is for whoever made the first account' do
      connect_slack
      sign_in member
      get '/boards'
      connect
      expect(response).to have_http_status(:not_found)
      delete '/slack_service'
      expect(SlackService.count).to eq 1
      get '/settings'
      expect(response).to redirect_to '/account'
    end

    it 'keeps a token that works, encrypted and never shown again' do
      sign_in owner
      connect(' xoxb-1-abc ')
      expect(response).to redirect_to '/settings'
      expect(slacked.pluck(:auth).uniq).to eq ['Bearer xoxb-1-abc']
      expect(SlackService.connection.select_value('SELECT token FROM slack_services')).not_to include 'xoxb'
      follow_redirect!
      expect(page).to include 'Slack is connected to Acme'
      expect(response.body).not_to include 'xoxb-1-abc'
      delete '/slack_service'
      expect(SlackService.current).to be_nil
    end

    it 'says what went wrong, and keeps nothing' do
      sign_in owner
      connect("xoxp-1\nx")
      expect(page).to include 'starts with xoxb-'
      expect(slacked).to be_empty
      { 'missing_scope' => 'missing a permission', 'invalid_auth' => 'didn’t accept that token', 'ratelimited' => 'can’t be reached' }.each do |error, message|
        slack_refuses('users.lookupByEmail', error)
        connect
        expect(page).to include message
      end
      expect(SlackService.current).to be_nil
    end
  end

  describe 'direct messages' do
    before do
      connect_slack
      sign_in owner
    end

    it 'go to those who asked, with a link, and can’t ping anyone' do
      card = todo.add_card!(title: 'Fix <!channel>', people: [member])
      member.update!(slack_about: ['comment'])
      post "/cards/#{card.id}/comments", params: { comment: { body: 'Now & <@U2>' } }, as: :json
      deliver
      expect(slacked.first).to include(method: 'users.lookupByEmail', email: 'member@example.com')
      expect(posts.sole).to eq(channel: 'U1', text: "Olive commented on “Fix &lt;!channel&gt;”, on the board R&amp;D:\n\nNow &amp; &lt;@U2&gt;\n<http://boards.example.com/boards/#{board.id}?card=#{card.id}|Open the card>")
    end

    it 'are for a Slack account with their address, and Account says when there is none' do
      patch '/notifications', params: { notify: { slack: ['', 'assigned'] } }
      expect(flash[:alert]).to be_nil
      slack_refuses('users.lookupByEmail', 'users_not_found')
      patch '/notifications', params: { notify: { slack: ['', 'assigned'] } }
      expect(owner.reload.slack_about).to eq ['assigned']
      follow_redirect!
      expect(page).to include 'nobody in Slack uses owner@example.com'
      SlackNoticeJob.perform_now(owner, 'Hi')
      expect(posts).to be_empty
    end

    it 'try again when Slack is busy, and not when it may have gone out' do
      slack_answers('chat.postMessage', status: 429)
      expect { SlackNoticeJob.perform_now(owner, 'Hi') }.to have_enqueued_job(SlackNoticeJob)
      slack_refuses('chat.postMessage', 'internal_error')
      expect { SlackNoticeJob.perform_now(owner, 'Hi') }.not_to have_enqueued_job
    end
  end

  describe 'a board’s channel' do
    def choose(channel) = patch("/boards/#{board.id}/slack_channel", params: { channel: }, as: :json)
    def add(title) = post("/lists/#{todo.id}/cards", params: { card: { title: } }, as: :json)

    before { connect_slack }

    it 'is told about new cards, until it is taken away' do
      sign_in owner
      choose '#projects'
      expect(response.parsed_body).to eq('channel' => 'projects')
      expect(posts.sole).to eq(channel: 'projects', text: 'New cards on R&amp;D will be posted here.')
      get "/boards/#{board.id}.json"
      expect(response.parsed_body['slack']).to eq('channel' => 'projects')

      sign_in member
      add 'A > B'
      card = Card.last
      deliver
      expect(posts.last).to eq(channel: 'C012345678', text: "Max added <http://boards.example.com/boards/#{board.id}?card=#{card.id}|A &gt; B> to R&amp;D, in To do")
      add 'Oops'
      Card.last.archive!
      deliver
      expect(posts.size).to eq 2

      sign_in owner
      delete "/boards/#{board.id}/slack_channel"
      add 'Quiet'
      deliver
      expect(posts.size).to eq 2
    end

    it 'is only for the board’s owner' do
      sign_in member
      choose 'projects'
      expect(response).to have_http_status(:not_found)
      get "/boards/#{board.id}.json"
      expect(response.parsed_body).not_to have_key('slack')
      expect(slacked).to be_empty
    end

    it 'can’t be a person, or somewhere Slack won’t post' do
      sign_in owner
      ['U012345678', '@max', 'two words', ''].each do |name|
        choose name
        expect(response.status).to be_in([400, 422])
      end
      expect(slacked).to be_empty
      slack_refuses('chat.postMessage', 'channel_not_found')
      choose 'nowhere'
      expect(response.parsed_body['error']).to include 'can’t post there'
      expect(board.reload.slack_channel).to be_nil
    end

    it 'is forgotten once it is gone' do
      board.update!(slack_channel: 'C012345678', slack_channel_name: 'projects')
      slack_refuses('chat.postMessage', 'is_archived')
      NewCardJob.perform_now(todo.add_card!(title: 'One'), 'Max')
      expect(board.reload).to have_attributes(slack_channel: nil, slack_channel_name: nil)
    end
  end

  describe 'mentions' do
    let(:card) { todo.add_card!(title: 'Paint') }

    def named(body) = card.comments.new(user: owner, body:).mentioned.map(&:display_name)

    it 'find people on the board by name, the longest first' do
      board.add_person!(User.create!(email: 'ms@example.com', password: 'password', name: 'Max Smith'))
      User.create!(email: 'out@example.com', password: 'password', name: 'Stranger')
      expect(named('Hi @max, look')).to eq ['Max']
      expect(named('Hi @Max Smith!')).to eq ['Max Smith']
      expect(named('@Max Smith and @Max')).to contain_exactly('Max Smith', 'Max')
      expect(named('mail a@max.com, @Maxine, @Stranger')).to eq []
    end

    it 'reach someone who isn’t on the card, once, but never the author' do
      connect_slack
      sign_in owner
      [owner, member].each { |person| person.update!(slack_about: %w[mention comment]) }
      card.people = [owner, member]
      post "/cards/#{card.id}/comments", params: { comment: { body: '@Max @Olive which white?' } }, as: :json
      deliver
      expect(posts.sole[:text]).to start_with 'Olive mentioned you on “Paint”'
      card.people = []
      post "/cards/#{card.id}/comments", params: { comment: { body: 'Nobody' } }, as: :json
      post "/cards/#{card.id}/comments", params: { comment: { body: 'And @Max?' } }, as: :json
      deliver
      expect(posts.size).to eq 2
    end
  end
end
