RSpec.describe 'Texts' do
  let!(:owner) { User.create!(email: 'owner@example.com', password: 'password', name: 'Olive') }
  let!(:member) { User.create!(email: 'member@example.com', password: 'password', name: 'Max') }
  let(:keys) { { account_sid: "AC#{'c' * 32}", auth_token: 'd' * 32, sender: '+1 555 000 2222' } }

  before do
    Rails.cache.clear
    fake_twilio
  end

  def sign_in_as(someone)
    sign_in someone
    get '/boards'
  end

  def page = Nokogiri::HTML(response.body).at('main').text.squish

  describe 'Twilio’s keys' do
    it 'are for whoever made the first account' do
      connect_twilio
      sign_in_as member
      get '/settings'
      expect(page).not_to include 'Twilio'
      patch '/text_service', params: { text_service: keys }
      expect(response).to have_http_status(:not_found)
      delete '/text_service'
      expect(response).to have_http_status(:not_found)
      expect(TextService.current.auth_token).to eq 'b' * 32
    end

    context 'when signed in as them' do
      before { sign_in_as owner }

      it 'are checked, stored encrypted and never shown again' do
        patch '/text_service', params: { text_service: keys }
        expect(response).to redirect_to '/settings'
        expect(sent.sole).to include(path: "/2010-04-01/Accounts/#{keys[:account_sid]}.json", auth: "Basic #{Base64.strict_encode64("#{keys[:account_sid]}:#{keys[:auth_token]}")}")
        expect(TextService.current).to have_attributes(sender: '+15550002222', auth_token: keys[:auth_token])
        expect(TextService.connection.select_value('SELECT auth_token FROM text_services')).not_to include keys[:auth_token]
        follow_redirect!
        expect(response.body).to include keys[:account_sid]
        expect(response.body).not_to include keys[:auth_token]
      end

      it 'can be changed without typing the token again, unless the account changes' do
        connect_twilio
        patch '/text_service', params: { text_service: { account_sid: "AC#{'a' * 32}", auth_token: '', sender: "MG#{'e' * 32}" } }
        expect(TextService.current).to have_attributes(sender: "MG#{'e' * 32}", auth_token: 'b' * 32)
        patch '/text_service', params: { text_service: keys.merge(auth_token: '') }
        expect(response).to have_http_status(:unprocessable_content)
        expect(TextService.current.account_sid).to eq "AC#{'a' * 32}"
      end

      it 'are not kept when they are mistyped, refused, closed or can’t be checked' do
        patch '/text_service', params: { text_service: keys.merge(account_sid: 'AC/../x') }
        expect(page).to include 'Account SID starts with AC'
        expect(sent).to be_empty
        { [401, ''] => 'didn’t accept', [200, { status: 'closed' }] => 'didn’t accept', [500, ''] => 'can’t be reached' }.each do |answer, message|
          twilio_answers(*answer)
          patch '/text_service', params: { text_service: keys }
          expect(page).to include message
        end
        expect(TextService.current).to be_nil
      end

      it 'can be taken out' do
        connect_twilio
        delete '/text_service'
        expect(TextService.current).to be_nil
      end
    end
  end

  describe 'someone’s own number' do
    before do
      connect_twilio
      sign_in_as member
    end

    def add(number = '480 555 1234') = post('/phone', params: { phone: { number: } })

    it 'is confirmed with a code, and then they choose what to hear about' do
      cookies[:time_zone] = 'America/Phoenix'
      add
      follow_redirect!
      expect(page).to include 'We texted a code to +14805551234'
      post '/phone/confirm', params: { code: '000' }
      follow_redirect!
      expect(page).to include 'wrong or too old'
      post '/phone/confirm', params: { code: bodies.last[/\d{6}/] }
      follow_redirect!
      expect(page).to include 'You’ll get texts on this number', 'Sent to +14805551234'
      patch '/phone', params: { phone: { on_assigned: '1', on_comment: '0', on_due: '0', confirmed_at: nil } }
      expect(member.reload.phone).to have_attributes(on_assigned: true, on_comment: false, on_due: false, confirmed?: true, time_zone: 'America/Phoenix')
      delete '/phone'
      expect(Phone.count).to eq 0
    end

    it 'has to be confirmed again when it changes' do
      member.create_phone!(number: '+14805551234', confirmed_at: Time.current)
      add '480 555 9999'
      expect(member.reload.phone).to have_attributes(number: '+14805559999', confirmed?: false)
    end

    it 'explains what went wrong' do
      add '123'
      expect(page).to include 'needs its country code'
      { [400, { code: 21_610, message: 'x' }] => 'replied STOP', [400, { code: 21_211, message: 'Not a real number' }] => 'Not a real number', [401, ''] => 'couldn’t be sent' }.each do |answer, message|
        twilio_answers(*answer)
        add
        follow_redirect!
        expect(page).to include message
      end
      allow(Net::HTTP).to receive(:start).and_raise(Net::ReadTimeout)
      Rails.cache.clear
      add
      expect(flash[:alert]).to include 'couldn’t be sent'
      expect(Phone.count).to eq 0
    end

    it 'can’t be used to flood someone with codes' do
      7.times { add }
      expect(bodies.size).to eq 5
      expect(flash[:alert]).to include 'Wait an hour'
    end

    it 'can’t be added before Twilio is connected' do
      TextService.current.destroy!
      add
      expect(Phone.count).to eq 0
      get '/settings'
      expect(page).to include 'hasn’t set up texts yet'
    end
  end

  describe 'what people hear about' do
    let(:board) { owner.owned_boards.create!(name: 'Kitchen') }
    let(:card) { board.lists.order(:position).first.add_card!(title: 'Order cabinets') }

    before do
      connect_twilio
      board.add_person!(member)
      member.create_phone!(number: '+14805551234', confirmed_at: Time.current)
      owner.create_phone!(number: '+14805550000', confirmed_at: Time.current)
      card
      sign_in_as owner
    end

    # The first round decides who to text, the second texts them
    def deliver = 2.times { perform_enqueued_jobs }

    def put_on(*people) = patch("/cards/#{card.id}", params: { card: { person_ids: people.map(&:id) } }, as: :json)

    it 'is being put on a card by someone else, once' do
      put_on(owner, member)
      put_on(owner, member)
      expect { deliver }.to change(sent, :size).by(1)
      expect(sent.last).to include(To: '+14805551234', Body: 'Olive put you on "Order cabinets" (Kitchen)')
    end

    it 'includes new cards, and a link when the server has a domain' do
      allow(Rails.configuration.x).to receive(:url).and_return('https://boards.example.com')
      post "/lists/#{card.list_id}/cards", params: { card: { title: 'New', person_ids: [member.id] } }, as: :json
      deliver
      expect(bodies).to eq [%(Olive put you on "New" (Kitchen) https://boards.example.com/boards/#{board.id}?card=#{response.parsed_body['id']})]
    end

    it 'is not a slip that was undone' do
      put_on(member)
      put_on
      deliver
      expect(sent).to be_empty
    end

    it 'is a comment on their card, but not their own or a deleted one' do
      card.people = [owner, member]
      post "/cards/#{card.id}/comments", params: { comment: { body: "Which\nwhite?" } }, as: :json
      deliver
      expect(sent.pluck(:To, :Body)).to eq [['+14805551234', 'Olive on "Order cabinets" (Kitchen): Which white?']]
      post "/cards/#{card.id}/comments", params: { comment: { body: 'Oops' } }, as: :json
      delete "/comments/#{response.parsed_body['id']}"
      deliver
      expect(sent.size).to eq 1
    end

    it 'is only what they asked for' do
      member.phone.update!(on_assigned: false, on_comment: false)
      put_on(member)
      post "/cards/#{card.id}/comments", params: { comment: { body: 'Hi' } }, as: :json
      deliver
      expect(sent).to be_empty
    end
  end
end
