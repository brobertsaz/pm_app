require 'rails_helper'

RSpec.describe 'Landing page' do
  before { Rails.cache.clear }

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
    expect(response.body).to include "You’re on the list"
  end

  it 'says what is wrong with a bad address, and keeps what was typed' do
    join 'sam@example'
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include('Enter an email address', 'value="sam@example"')
    expect(WaitlistEntry.count).to eq 0
  end

  it 'never tells anyone they joined when the hidden box was filled in' do
    join 'bot@example.com', leave_blank: 'spam'
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include 'Try once more'
    expect(response.body).not_to include 'You’re on the list'
    expect(WaitlistEntry.count).to eq 0
  end

  it 'takes people back to the form they used' do
    join 'nope', form: 'end'
    expect(response.body.scan('Enter an email address').size).to eq 1
    expect(response.body.index('Enter an email address')).to be > response.body.index('id="join-end"')

    join 'sam@example.com', form: 'end'
    expect(response).to redirect_to '/#join-end'

    get '/waitlist'
    expect(response).to redirect_to '/'
  end

  it 'stops someone who keeps trying, on the form they used' do
    11.times { join 'nope', form: 'end' }
    expect(response).to have_http_status(:too_many_requests)
    expect(response.body.index('Too many tries')).to be > response.body.index('id="join-end"')
  end

  it 'offers no way to make an account' do
    get '/users/sign_in'
    expect(response.body).to include 'Wobble'
    expect(response.body).not_to match(/sign up/i)
    expect { post '/users', params: { user: { email: 'sneak@example.com', password: 'password' } } }.not_to change(User, :count)
    expect(response).to have_http_status(:not_found)
  end
end
