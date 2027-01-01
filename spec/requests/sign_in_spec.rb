RSpec.describe 'Signing in' do
  let!(:owner) { User.create!(email: 'owner@example.com', password: 'password', name: 'Olive') }

  def try(password, email: owner.email, from: '10.0.0.1')
    post '/users/sign_in', params: { user: { email:, password: } }, env: { 'REMOTE_ADDR' => from }
  end

  def signed_in? = get('/account') == 200

  it 'stops one computer after 30 tries, whoever it tries, until an hour has passed' do
    30.times { |n| try('wrong', email: "someone#{n}@example.com", from: '203.0.113.5') }
    expect(response.body).to match(/Invalid email or password/i)
    try('password', from: '203.0.113.5')
    expect(flash[:alert]).to include 'Wait an hour'
    expect(signed_in?).to be false

    travel 61.minutes
    try('password', from: '203.0.113.5')
    expect(signed_in?).to be true
  end

  it 'stops guesses at one person from many computers, and nobody else' do
    other = User.create!(email: 'other@example.com', password: 'password', name: 'Sam')
    30.times { |n| try('wrong', email: ' Owner@example.com', from: "203.0.113.#{n + 1}") }
    try('password', from: '203.0.113.99')
    expect(signed_in?).to be false
    try('password', email: other.email, from: '203.0.113.99')
    expect(signed_in?).to be true
  end
end
