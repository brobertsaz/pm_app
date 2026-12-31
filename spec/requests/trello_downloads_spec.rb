require 'rails_helper'

RSpec.describe 'Trello downloads' do
  let(:user) { User.create!(email: 'a@example.com', password: 'password') }
  let(:board) { user.owned_boards.create!(name: 'Shop') }

  before do
    allow(TrelloDownloadJob).to receive(:perform_later)
    sign_in user
    get '/boards'
  end

  def start(board, key: 'key', token: 'token')
    post "/boards/#{board.id}/trello_download", params: { trello_key: key, trello_token: token }, as: :json
  end

  it 'starts once Trello accepts the key and token, without storing them' do
    allow_any_instance_of(TrelloClient).to receive(:check!)
    start(board)
    expect(response.parsed_body['state']).to eq 'running'
    expect(TrelloDownloadJob).to have_received(:perform_later).with(board, 'key', 'token')
    expect(board.reload.trello_download.to_s).not_to include 'token'
  end

  it 'refuses a malformed token and other people\'s boards' do
    start(board, token: "x\", evil=\"\r\n")
    expect(response).to have_http_status(:unprocessable_content)
    start(User.create!(email: 'b@example.com', password: 'password').owned_boards.create!(name: 'Private'))
    expect(response).to have_http_status(:not_found)
    expect(TrelloDownloadJob).not_to have_received(:perform_later)
  end
end
