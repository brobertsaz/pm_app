RSpec.describe BoardChannel, type: :channel do
  let(:owner) { User.create!(email: 'owner@example.com', password: 'password', name: 'Olive') }
  let(:member) { User.create!(email: 'member@example.com', password: 'password', name: 'Max') }
  let(:board) { owner.owned_boards.create!(name: 'Kitchen') }

  it 'lets people on the board listen, and nobody else' do
    stub_connection current_user: member
    subscribe id: board.id
    expect(subscription).to be_rejected

    board.add_person!(member)
    subscribe id: board.id
    expect(subscription).to be_confirmed
    expect(subscription).to have_stream_for board
  end
end

RSpec.describe ApplicationCable::Connection, type: :channel do
  it 'turns away anyone who is not signed in' do
    warden = instance_double(Warden::Proxy, user: nil)
    expect { connect '/cable', env: { 'warden' => warden } }.to have_rejected_connection
  end
end
