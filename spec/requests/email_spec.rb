RSpec.describe 'Email' do
  let!(:owner) { User.create!(email: 'owner@example.com', password: 'password', name: 'Olive') }
  let!(:member) { User.create!(email: 'member@example.com', password: 'password', name: 'Max') }

  before { Rails.cache.clear }

  def sign_in_as(someone)
    sign_in someone
    get '/boards'
  end

  def page = Nokogiri::HTML(response.body).at('main').text.squish

  describe 'the mail server’s settings' do
    let(:settings) { { host: '127.0.0.1', port: mail_server.port, username: 'wobble', password: 'app-password', sender: 'boards@example.com' } }

    def save(**changes) = patch('/mail_service', params: { mail_service: settings.merge(changes) })

    it 'are for whoever made the first account' do
      connect_mail
      sign_in_as member
      get '/settings'
      expect(response).to redirect_to '/account'
      save
      expect(response).to have_http_status(:not_found)
      delete '/mail_service'
      expect(response).to have_http_status(:not_found)
      expect(MailService.current.sender).to eq 'wobble@example.com'
    end

    context 'when signed in as them' do
      before { sign_in_as owner }

      it 'are kept once a test email went through, encrypted and never shown again' do
        save
        expect(response).to redirect_to '/settings'
        expect(mails.sole).to have_attributes(to: ['owner@example.com'], from: ['boards@example.com'], subject: 'Wobble can send email')
        expect(MailService.current).to have_attributes(password: 'app-password', url: 'http://www.example.com')
        expect(MailService.connection.select_value('SELECT password FROM mail_services')).not_to include 'app-password'
        follow_redirect!
        expect(page).to include 'We sent a test to owner@example.com'
        expect(response.body).not_to include 'app-password'
      end

      it 'can be changed without typing the password again, unless the server or username changes' do
        connect_mail
        save(password: '', sender: 'new@example.com')
        expect(MailService.current).to have_attributes(sender: 'new@example.com', password: 'app-password')
        [{ host: 'localhost' }, { username: 'other' }].each do |change|
          save(password: '', **change)
          expect(response).to have_http_status(:unprocessable_content)
        end
        expect(mails.size).to eq 1
        expect(MailService.current).to have_attributes(host: '127.0.0.1', username: 'wobble')
      end

      it 'are not kept when they are mistyped or the test doesn’t go through' do
        save(host: 'smtp.example.com/x', sender: 'nobody')
        expect(page).to include 'Mail server is a name like', 'Send from is an email address'
        save(password: 'wrong')
        expect(page).to include 'didn’t accept that username and password'
        mail_server.refuses_mail = true
        save
        expect(page).to include 'wouldn’t send a test: 550 No such mailbox'
        mail_server.stop
        save
        expect(page).to include 'can’t be reached'
        expect(MailService.current).to be_nil
        @mail_server = nil
      end

      it 'can be taken out' do
        connect_mail
        delete '/mail_service'
        expect(MailService.current).to be_nil
      end
    end

    it 'never let the password go over a network unencrypted' do
      connection = lambda do |port|
        service = MailService.new(host: 'smtp.example.com', port:, username: 'a', password: 'b', sender: 'a@example.com')
        Mailer.connected(service, 'a@example.com').delivery_method.send(:build_smtp_session)
      end
      expect(connection.call(587)).to be_starttls_always
      expect(connection.call(465)).to be_tls
    end
  end

  describe 'a forgotten password' do
    def ask(email = 'member@example.com') = post('/users/password', params: { user: { email: } })

    it 'is offered only when the server can send email' do
      get '/users/sign_in'
      expect(page).not_to include 'Forgot'
      get '/users/password/new'
      expect(response).to redirect_to '/users/sign_in'
      ask
      expect(enqueued_jobs).to be_empty
      connect_mail
      get '/users/sign_in'
      expect(page).to include 'Forgot your password?'
      get '/users/password/new'
      expect(response).to have_http_status(:ok)
    end

    context 'when it can' do
      before { connect_mail }

      it 'is replaced through a link that works once and leads to the saved address, whatever the request says' do
        host! 'evil.example.net'
        ask
        perform_enqueued_jobs
        expect(mails.sole.to).to eq ['member@example.com']
        link = mails.sole.text_part.decoded[/http\S+/]
        expect(link).to start_with 'http://boards.example.com:3000/users/password/edit?reset_password_token='
        host! 'www.example.com'
        get URI(link).request_uri
        expect(response).to have_http_status(:ok)
        change = { user: { reset_password_token: link[/token=(.+)/, 1], password: 'something new', password_confirmation: 'something new' } }
        put '/users/password', params: change
        expect(member.reload.valid_password?('something new')).to be true
        delete '/users/sign_out'
        put '/users/password', params: change.deep_merge(user: { password: 'used again', password_confirmation: 'used again' })
        expect(page).to include 'token is invalid'
        expect(member.reload.valid_password?('something new')).to be true
      end

      it 'gets the same answer for an address nobody has' do
        answers = %w[member@example.com nobody@example.com].map do |email|
          ask(email)
          [response.status, response.location, flash[:notice]]
        end
        expect(answers.uniq.size).to eq 1
        perform_enqueued_jobs
        expect(mails.size).to eq 1
      end

      it 'can’t be used to flood someone' do
        5.times { |n| ask(n.even? ? 'member@example.com' : ' Member@Example.com') }
        expect(flash[:alert]).to include 'Wait an hour'
        expect(enqueued_jobs.size).to eq 3
      end

      it 'is tried again when the mail server is busy, and not when it refuses' do
        mail_server.busy = true
        ask
        perform_enqueued_jobs
        expect(enqueued_jobs.size).to eq 1
        mail_server.busy = false
        perform_enqueued_jobs
        expect(mails.size).to eq 1
        mail_server.refuses_sign_in = true
        ask
        perform_enqueued_jobs
        expect(enqueued_jobs).to be_empty
      end

      it 'keeps the link out of the jobs table' do
        ask
        expect(enqueued_jobs.sole['arguments']).to eq [{ '_aj_globalid' => member.to_gid.to_s }]
      end
    end
  end

  describe 'an invite' do
    let(:board) { owner.owned_boards.create!(name: 'Kitchen') }

    def invite(email = 'new@example.com') = post("/boards/#{board.id}/invite/email", params: { email: }, as: :json)

    before { sign_in_as owner }

    it 'is emailed with the board’s link, making one if there is none' do
      connect_mail
      invite
      expect(response).to have_http_status(:created)
      expect(mails.sole).to have_attributes(to: ['new@example.com'], subject: 'Olive invited you to Kitchen')
      link = mails.sole.text_part.decoded[/http\S+/]
      expect(link).to eq "http://boards.example.com:3000/invites/#{board.reload.invite_token}?email=new%40example.com"
      reset!
      get link
      expect(Nokogiri::HTML(response.body).at('#user_email')['value']).to eq 'new@example.com'
      expect { invite('other@example.com') }.not_to(change { board.reload.invite_token })
      travel_to(8.days.from_now) do
        sign_in_as owner
        expect { invite }.to(change { board.reload.invite_token })
      end
    end

    it 'leaves no link behind when it couldn’t be sent' do
      connect_mail
      invite("a@example.com\r\nBcc: b@example.com")
      expect(response.parsed_body['error']).to include 'Enter an email address'
      mail_server.refuses_mail = true
      invite
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body['error']).to include 'couldn’t be sent'
      expect(board.reload.invite_token).to be_nil
    end

    it 'is the owner’s to send, and only when the server can' do
      emails = lambda do
        get "/boards/#{board.id}.json"
        response.parsed_body['emails']
      end
      invite
      expect(response).to have_http_status(:not_found)
      expect(emails.call).to be false
      connect_mail
      expect(emails.call).to be true
      board.add_person!(member)
      sign_in_as member
      expect(emails.call).to be_nil
      invite
      expect(response).to have_http_status(:not_found)
      expect(mails).to be_empty
    end

    it 'can’t be used to send endless email' do
      connect_mail
      21.times { invite }
      expect(response).to have_http_status(:too_many_requests)
      expect(mails.size).to eq 20
    end
  end
end
