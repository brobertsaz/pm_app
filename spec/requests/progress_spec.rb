RSpec.describe 'Progress' do
  let(:owner) { User.create!(email: 'owner@example.com', password: 'password', name: 'Olive') }
  let(:board) { owner.owned_boards.create!(name: 'App') }
  let(:card) { board.lists.first.add_card!(title: 'Login') }

  it 'is set up from the board and its cards' do
    sign_in owner
    patch "/boards/#{board.id}", params: { board: { uses_points: true, target_on: '2027-02-14' } }, as: :json
    patch "/cards/#{card.id}", params: { card: { points: 3 } }, as: :json
    expect(response.parsed_body['points']).to eq 3
    patch "/cards/#{card.id}", params: { card: { points: -1 } }, as: :json
    expect(response).to have_http_status(:unprocessable_content)
    get "/boards/#{board.id}/progress"
    expect(response.parsed_body).to include('uses_points' => true, 'total' => 3, 'target_on' => '2027-02-14')
  end

  it 'is only for people on the board' do
    sign_in User.create!(email: 'stranger@example.com', password: 'password', name: 'Sam')
    get "/boards/#{board.id}/progress"
    expect(response).to have_http_status(:not_found)
  end
end
