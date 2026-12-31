RSpec.describe 'Other pages in a browser' do
  before { fake_twilio }

  it 'connects Twilio, confirms a number and picks what to hear about' do
    owner = User.create!(email: 'olive@example.com', password: 'password', name: 'Olive')
    sign_in owner
    visit '/settings'
    fill_in 'Account SID', with: "AC#{'a' * 32}"
    fill_in 'Auth token', with: 'b' * 32
    fill_in 'text_service[sender]', with: '+15550001111'
    click_on 'Connect Twilio'
    expect(page).to have_text('Twilio is connected')
    find('.account-button').click
    click_on 'Account'
    fill_in 'Your mobile number', with: '(480) 555-1234'
    click_on 'Text me a code'
    expect(page).to have_text('We texted a code to +14805551234')
    fill_in 'Code', with: bodies.last[/\d{6}/]
    click_on 'Confirm'
    uncheck 'notify_text_comment'
    within(first('.settings section, .settings .panel')) { click_on 'Save' }
    expect(page).to have_text('Saved.') # or the box would be looked at before it was saved
    expect(page).to have_unchecked_field('notify_text_comment').and have_field('notify_email_comment', disabled: true)
    expect(owner.reload.text_about).to eq %w[assigned mention due]
  end

  it 'connects email, invites someone with it and lets them reset a password' do
    owner = User.create!(email: 'olive@example.com', password: 'password', name: 'Olive')
    member = User.create!(email: 'max@example.com', password: 'password', name: 'Max')
    board = owner.owned_boards.create!(name: 'Kitchen')
    sign_in owner
    visit '/settings'
    fill_in 'Mail server', with: '127.0.0.1'
    fill_in 'Port', with: mail_server.port
    fill_in 'Username', with: 'wobble'
    fill_in 'Password', with: 'app-password'
    fill_in 'mail_service[sender]', with: 'wobble@example.com'
    click_on 'Connect email'
    expect(page).to have_text('We sent a test to olive@example.com')

    visit "/boards/#{board.id}"
    click_on 'People'
    fill_in 'Their email address', with: member.email
    click_on 'Send invite'
    expect(page).to have_text('Invite sent to max@example.com')
    visit '/'
    find('.account-button').click
    click_on 'Sign out'
    expect(page).to have_no_css('.topbar')

    visit '/users/sign_in'
    click_on 'Forgot your password?'
    fill_in 'Email', with: member.email
    click_on 'Email me a link'
    expect(page).to have_text('you will receive a password recovery link')
    perform_enqueued_jobs
    visit mails.last.text_part.decoded[/http\S+/]
    fill_in 'New password', with: 'wobbly-lime-7291-shelf'
    click_on 'Save password'
    expect(page).to have_current_path('/')
    expect(mails.map(&:subject)).to eq ['Wobble can send email', 'Olive invited you to Kitchen', 'Choose a new password']
  end

  it 'welcomes the first person on a new install with a board to play with', :motion do
    allow(Rails.configuration.x).to receive(:self_hosted).and_return(true)
    visit '/'
    expect(page).to have_css('.welcome-board')
    fill_in 'Your name', with: 'Olive'
    fill_in 'user[email]', with: 'first@example.com'
    fill_in 'user[password]', with: 'wobbly-lime-7291-shelf'
    click_on 'Make my account'
    expect(page).to have_text('Make your first board')
    expect(User.sole).to be_admin
  end

  it 'keeps the mode and flavour that were chosen, and can go back to matching the computer' do
    look = -> { page.evaluate_script('[document.documentElement.dataset.theme, document.documentElement.dataset.flavour]') }
    sign_in User.create!(email: 'olive@example.com', password: 'password')
    visit '/settings'
    computer = look.call.first
    other = computer == 'dark' ? 'Light' : 'Dark'
    click_on 'Theme'
    expect(page).to have_checked_field('Match my computer').and have_checked_field('Plain')
    choose other
    choose 'Berry'
    expect(look.call).to eq [other.downcase, 'berry']
    page.refresh
    expect(look.call).to eq [other.downcase, 'berry']
    click_on 'Theme'
    expect(page).to have_checked_field(other).and have_checked_field('Berry')
    choose 'Match my computer'
    expect(look.call).to eq [computer, 'berry']
  end
end
