RSpec.describe 'Account and Settings' do
  let!(:owner) { User.create!(email: 'owner@example.com', password: 'password', name: 'Olive') }
  let!(:member) { User.create!(email: 'member@example.com', password: 'password', name: 'Max') }

  def headings = response.parsed_body.css('main h2').map { |h| h.text.strip }
  def links = response.parsed_body.css('.topbar-account a').pluck('href')

  it 'keeps what is personal apart from what the server uses' do
    sign_in owner
    get '/account'
    expect(headings).to eq ['Notify me', 'Texts', 'AI tools', 'Signed in']
    expect(links).to eq ['/account', '/settings']
    get '/settings'
    expect(headings).to eq %w[Email Slack Twilio People]
  end

  it 'gives everyone an account page, and only whoever runs the server its settings' do
    sign_in member
    get '/account'
    expect(headings).to eq ['Notify me', 'Texts', 'AI tools', 'Signed in']
    expect(links).to eq ['/account']
    get '/settings'
    expect(response).to redirect_to '/account'
  end
end
