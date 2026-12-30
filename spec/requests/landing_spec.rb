require 'rails_helper'

RSpec.describe 'Landing page' do
  def join(email, **more) = post('/waitlist', params: { email:, **more })

  it 'greets signed-out visitors, and gives everyone else Today' do
    get '/'
    expect(response.body).to include 'Join the waitlist'

    sign_in User.create!(email: 'a@example.com', password: 'password')
    get '/'
    expect(response.body).to include 'data-vue="Today"'
  end

  it 'adds an address once, and answers the same the second time' do
    2.times do
      join ' Sam@Example.com '
      expect(response).to redirect_to '/'
    end
    expect(WaitlistEntry.pluck(:email)).to eq ['sam@example.com']
    follow_redirect!
    expect(response.body).to include "You're on the list"
  end

  it 'says what is wrong with a bad address, and keeps what was typed' do
    join 'sam@example'
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include('Enter an email address', 'value="sam@example"')
    expect(WaitlistEntry.count).to eq 0
  end

  it 'quietly ignores bots' do
    join 'bot@example.com', website: 'spam'
    expect(response).to redirect_to '/'
    expect(WaitlistEntry.count).to eq 0
  end
end
