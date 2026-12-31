RSpec.describe 'Setting up a new install' do
  let(:account) { { user: { name: 'Olive', email: 'olive@example.com', password: 'password' } } }

  context 'when self-hosted' do
    before { allow(Rails.configuration.x).to receive(:self_hosted).and_return(true) }

    it 'makes the first account from the front page and signs it in' do
      get '/'
      expect(response).to redirect_to '/setup'
      post '/setup', params: { user: account[:user].merge(name: '') }
      expect(response).to have_http_status(:unprocessable_content)
      post '/setup', params: account
      expect(response).to redirect_to '/boards'
      follow_redirect!
      expect(response).to have_http_status(:ok)
    end

    it 'is closed once someone has an account' do
      User.create!(email: 'first@example.com', password: 'password')
      get '/setup'
      expect(response).to redirect_to '/users/sign_in'
      expect { post '/setup', params: account }.not_to change(User, :count)
    end
  end

  it 'is closed everywhere else' do
    expect { post '/setup', params: account }.not_to change(User, :count)
    get '/setup'
    expect(response).to redirect_to '/users/sign_in'
  end
end
