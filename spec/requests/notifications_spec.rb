RSpec.describe 'Notifications' do
  let!(:owner) { User.create!(email: 'owner@example.com', password: 'password', name: 'Olive') }
  let(:member) { User.create!(email: 'member@example.com', password: 'password', name: 'Max') }
  let(:board) { owner.owned_boards.create!(name: 'Kitchen') }
  let(:todo) { board.lists.order(:position).first }
  let(:card) { todo.add_card!(title: 'Order cabinets') }

  before { fake_twilio }

  def page = Nokogiri::HTML(response.body)
  def boxes(state = '') = page.css(".notify input[type=checkbox]#{state}").pluck('id')
  def deliver = 2.times { perform_enqueued_jobs }
  def put_on(*people) = patch("/cards/#{card.id}", params: { card: { person_ids: people.map(&:id) } }, as: :json)

  describe 'choosing' do
    before { sign_in member }

    it 'is always shown, and says what is missing' do
      get '/account'
      expect(boxes('[disabled]').size).to eq 12
      expect(page.at('main').text.squish).to include 'Email isn’t set up on this server.', 'Texts aren’t set up on this server.'
      expect(page.css('a[href="/settings#email"]')).to be_empty

      sign_in owner
      connect_twilio
      get '/account'
      expect(page.css('a[href="/settings#email"], a[href="#texts"]').size).to eq 2
    end

    it 'keeps each way apart, starts with no email, and ignores what can’t be chosen' do
      connect_mail
      get '/account'
      expect(boxes('[checked]')).to be_empty
      cookies[:time_zone] = 'America/Phoenix'
      patch '/notifications', params: { notify: { email: ['', 'due', 'nonsense'], text: [''] } }
      expect(response).to redirect_to '/account'
      expect(member.reload).to have_attributes(email_about: ['due'], text_about: %w[assigned mention comment due], time_zone: 'America/Phoenix')
      follow_redirect!
      expect(boxes('[checked]')).to eq ['notify_email_due']
      patch '/notifications', params: { notify: { email: [''] } }
      expect(member.reload.email_about).to eq []
    end
  end

  describe 'by email' do
    before do
      connect_mail
      board.add_person!(member)
      sign_in owner
    end

    it 'is a page with a button, where what people type is only text' do
      board.update!(color: 'violet')
      card = todo.add_card!(title: '<b>Tiles</b>', people: [member])
      member.update!(email_about: ['comment'])
      post "/cards/#{card.id}/comments", params: { comment: { body: "One\n<img src=x>" } }, as: :json
      deliver
      html = mails.sole.html_part.decoded.force_encoding('UTF-8')
      mail = Nokogiri::HTML(html)
      expect(mail.at('h1').text).to eq "Olive commented on “<b>Tiles</b>”, on the board #{board.name}"
      expect(mail.css('img, h1 b')).to be_empty
      expect(mail.text).to include '<img src=x>'
      expect(mail.at('a')).to have_attributes(text: 'Open the card')
      expect(mail.at('a')['href']).to eq "http://boards.example.com:3000/boards/#{board.id}?card=#{card.id}"
      expect(html).to include Mailer::TINTS['violet']
      expect(Mailer::TINTS.keys).to match_array Board::COLORS
    end

    it 'comes for being put on a card, with links' do
      member.update!(email_about: ['assigned'])
      put_on(owner, member)
      deliver
      mail = mails.sole
      expect(mail).to have_attributes(to: ['member@example.com'], subject: 'Olive put you on “Order cabinets”')
      expect(mail.text_part.decoded.force_encoding('UTF-8')).to include("http://boards.example.com:3000/boards/#{board.id}?card=#{card.id}", 'http://boards.example.com:3000/account')
    end

    it 'comes with the whole comment, for people on the card who asked, but not for its author' do
      [owner, member].each { |person| person.update!(email_about: ['comment']) }
      card.people = [owner, member]
      post "/cards/#{card.id}/comments", params: { comment: { body: "Which white?\n#{'x' * 200}" } }, as: :json
      deliver
      expect(mails.sole.to).to eq ['member@example.com']
      expect(mails.sole.text_part.decoded).to include "Which white?", 'x' * 200
      member.update!(email_about: ['due'])
      post "/cards/#{card.id}/comments", params: { comment: { body: 'Hi' } }, as: :json
      deliver
      expect(mails.size).to eq 1
    end

    it 'comes as well as a text for those who want both' do
      connect_twilio
      member.create_phone!(number: '+14805551234', confirmed_at: Time.current)
      member.update!(email_about: ['assigned'])
      put_on(member)
      deliver
      expect([mails.size, sent.size]).to eq [1, 1]
    end
  end

  describe 'what is due' do
    let(:morning) { ActiveSupport::TimeZone['America/Phoenix'].local(2026, 6, 1, 8, 5) }

    before do
      connect_twilio
      owner.create_phone!(number: '+14801234567', confirmed_at: Time.current)
      owner.update!(time_zone: 'America/Phoenix')
    end

    def run(at = morning) = travel_to(at) { perform_enqueued_jobs { DueJob.perform_now } }

    it 'comes once, on a morning where they are, with cards and steps' do
      connect_mail
      owner.update!(email_about: ['due'])
      %w[One Two Three].each { |title| todo.add_card!(title:, due_on: '2026-06-01') }
      todo.add_card!(title: 'Later', due_on: '2026-06-02').checklist_items.create!(title: 'Step', due_on: '2026-06-01')
      board.done_list.add_card!(title: 'Finished', due_on: '2026-06-01')

      run(morning - 10.minutes)
      expect([bodies, mails]).to eq [[], []]
      3.times { |i| run(morning + (15 * i).minutes) }
      expect(bodies).to eq ['Due today: One, Two, Three and 1 more.']
      expect(mails.sole.subject).to eq '4 things are due today'
      expect(mails.sole.text_part.decoded.squish).to include '- One - Two - Three - Step'
      run(morning + 1.day)
      expect(bodies.last).to eq 'Due today: Later.'
      expect(mails.last.subject).to eq 'Due today: Later'
    end

    it 'is not sent in the afternoon, when nothing is due, or to those who said no' do
      run
      todo.add_card!(title: 'One', due_on: '2026-06-02')
      run(morning + 1.day + 5.hours)
      owner.update!(text_about: [])
      run(morning + 1.day)
      expect(bodies).to be_empty
    end

    it 'leaves out what is someone else’s on a shared board' do
      board.add_person!(member)
      todo.add_card!(title: 'Anyone', due_on: '2026-06-01')
      todo.add_card!(title: 'Mine', due_on: '2026-06-01', people: [owner])
      run
      expect(bodies).to eq ['Due today: Mine.']
    end
  end
end
