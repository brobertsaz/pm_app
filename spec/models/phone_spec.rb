RSpec.describe Phone do
  let(:user) { User.create!(email: 'a@example.com', password: 'password', name: 'Ann') }
  let(:phone) { user.create_phone!(number: '555 123 4567'.sub('555', '480'), time_zone: 'America/Phoenix') }
  let(:code) { bodies.last[/\d{6}/] }

  before do
    fake_twilio
    connect_twilio
  end

  it 'tidies numbers, and wants a country code outside North America' do
    { '(480) 555-1234' => '+14805551234', '1 480.555.1234' => '+14805551234', '+44 7700 900123' => '+447700900123' }.each do |typed, saved|
      expect(described_class.tidy(typed)).to eq saved
    end
    ['07700 900123', '12345', '+0123456789', "+14805551234\nx", ''].each { |typed| expect(user.build_phone(number: typed)).not_to be_valid, typed }
  end

  describe 'confirming' do
    before { phone.send_code! }

    it 'takes the code once' do
      expect(sent.last).to include(To: '+14801234567', From: '+15550001111')
      expect(phone.code_digest).not_to include code
      expect(phone.confirm!(" #{code.first(3)} #{code.last(3)}")).to be true
      expect(phone).to be_confirmed
      expect(phone.confirm!(code)).to be false
    end

    it 'gives up after five wrong tries, even if the next is right' do
      5.times { expect(phone.confirm!('nope')).to be false }
      expect(phone.confirm!(code)).to be false
      phone.send_code!
      expect(phone.confirm!(bodies.last[/\d{6}/])).to be true
    end

    it 'stops taking a code after ten minutes' do
      travel(11.minutes) { expect(phone.confirm!(code)).to be false }
    end
  end

  describe 'what is due' do
    let(:board) { user.owned_boards.create!(name: 'Home') }
    let(:list) { board.lists.order(:position).first }
    let(:morning) { ActiveSupport::TimeZone['America/Phoenix'].local(2026, 6, 1, 8, 5) }

    before { phone.update!(confirmed_at: Time.current) }

    def run(at = morning) = travel_to(at) { perform_enqueued_jobs { DueTextsJob.perform_now } }

    it 'comes once, on a morning where they are, with cards and steps' do
      %w[One Two Three].each { |title| list.add_card!(title:, due_on: '2026-06-01') }
      list.add_card!(title: 'Later', due_on: '2026-06-02').checklist_items.create!(title: 'Step', due_on: '2026-06-01')
      board.done_list.add_card!(title: 'Finished', due_on: '2026-06-01')

      run(morning - 10.minutes)
      expect(bodies).to be_empty
      3.times { |i| run(morning + (15 * i).minutes) }
      expect(bodies).to eq ['Due today: One, Two, Three and 1 more.']
      run(morning + 1.day)
      expect(bodies.last).to eq 'Due today: Later.'
    end

    it 'is not sent in the afternoon, when nothing is due, or to those who said no' do
      run
      expect(bodies).to be_empty
      list.add_card!(title: 'One', due_on: '2026-06-02')
      run(morning + 1.day + 5.hours)
      phone.update!(on_due: false)
      run(morning + 1.day)
      expect(bodies).to be_empty
    end

    it 'leaves out what is someone else’s on a shared board' do
      board.add_person!(User.create!(email: 'b@example.com', password: 'password'))
      list.add_card!(title: 'Anyone', due_on: '2026-06-01')
      list.add_card!(title: 'Mine', due_on: '2026-06-01', people: [user])
      run
      expect(bodies).to eq ['Due today: Mine.']
    end
  end

  describe 'sending' do
    before { phone.update!(confirmed_at: Time.current) }

    def tell = perform_enqueued_jobs { phone.tell(:comment, 'Hi') }

    it 'forgets a number that replied STOP' do
      twilio_answers(400, code: 21_610, message: 'unsubscribed')
      tell
      expect(described_class.exists?(phone.id)).to be false
    end

    it 'tries again when Twilio is down, and not when it says no' do
      twilio_answers(503, '')
      phone.tell(:comment, 'Hi')
      expect { perform_enqueued_jobs(only: TextJob, at: Time.current) }.to have_enqueued_job(TextJob)
      sent.clear
      twilio_answers(400, code: 30_034, message: 'unregistered')
      tell
      twilio_answers(401, '')
      tell
      expect(sent.size).to be >= 2
      expect(phone.reload).to be_confirmed
    end

    it 'gives up in the end, and never tries again when the text may have gone out' do
      twilio_answers(503, '')
      allow(Rails.logger).to receive(:error)
      6.times { phone.tell(:comment, 'Hi') if enqueued_jobs.empty?; perform_enqueued_jobs }
      expect(Rails.logger).to have_received(:error).with(/given up on/)

      sent.clear
      allow(Net::HTTP).to receive(:start).and_raise(Net::ReadTimeout)
      tell
      expect(enqueued_jobs).to be_empty
    end

    it 'copes with a token it can no longer read' do
      allow_any_instance_of(TextService).to receive(:auth_token).and_raise(ActiveRecord::Encryption::Errors::Decryption)
      expect { tell }.not_to raise_error
      expect(sent).to be_empty
    end

    it 'does nothing for a number that is not confirmed, or once Twilio is disconnected' do
      phone.update!(confirmed_at: nil)
      tell
      phone.update!(confirmed_at: Time.current)
      TextService.current.destroy!
      tell
      expect(sent).to be_empty
    end
  end
end
