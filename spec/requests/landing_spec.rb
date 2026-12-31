require 'rails_helper'

RSpec.describe 'Landing page' do
  it 'greets signed-out visitors, and gives everyone else Today' do
    get '/'
    expect(response.body).to include('Get the code', 'https://github.com/brobertsaz/wobble')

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
