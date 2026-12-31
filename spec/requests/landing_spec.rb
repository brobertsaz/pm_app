require 'rails_helper'

RSpec.describe 'Front page' do
  it 'takes signed-out visitors to sign-in, and gives everyone else Today' do
    get '/'
    expect(response).to have_http_status(:found)
    2.times { follow_redirect! }
    expect(request.path).to eq '/users/sign_in'

    sign_in User.create!(email: 'a@example.com', password: 'password')
    get '/'
    expect(response.body).to include 'data-vue="Today"'
  end

  it 'offers no way to make an account' do
    get '/users/sign_in'
    expect(response.body).to include 'Wobble'
    expect(response.body).not_to match(/sign up/i)
    expect { post '/users', params: { user: { email: 'sneak@example.com', password: 'password' } } }.not_to change(User, :count)
    expect(response).to have_http_status(:not_found)
  end
end
