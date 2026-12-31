RSpec.describe 'Other pages in a browser' do
  before { fake_twilio }

  it 'connects Twilio, confirms a number and picks what to hear about' do
    owner = User.create!(email: 'olive@example.com', password: 'password', name: 'Olive')
    sign_in owner
    visit '/settings'
    fill_in 'Account SID', with: "AC#{'a' * 32}"
    fill_in 'Auth token', with: 'b' * 32
    fill_in 'Send from', with: '+15550001111'
    click_on 'Connect Twilio'
    expect(page).to have_text('Twilio is connected')
    fill_in 'Your mobile number', with: '(480) 555-1234'
    click_on 'Text me a code'
    expect(page).to have_text('We texted a code to +14805551234')
    fill_in 'Code', with: bodies.last[/\d{6}/]
    click_on 'Confirm'
    uncheck 'someone comments on a card I’m on'
    within(first('.settings section, .settings .panel')) { click_on 'Save' }
    expect(page).to have_unchecked_field('someone comments on a card I’m on')
    expect(owner.reload.phone).to have_attributes(on_comment: false, on_due: true)
  end

  it 'joins the waitlist without leaving the page' do
    visit '/'
    page.execute_script('window.stayed = true')
    within(first('.join')) do
      find('[type=email]').set('ann@example.com')
      find('button').click
    end
    expect(page).to have_css('.joined-card', text: 'ann@example.com')
    expect(page.evaluate_script('window.stayed')).to be true
    expect(WaitlistEntry.pluck(:email)).to eq ['ann@example.com']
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

  it 'keeps the theme that was chosen' do
    sign_in User.create!(email: 'olive@example.com', password: 'password')
    visit '/settings'
    before = page.evaluate_script('document.documentElement.dataset.theme')
    find('[data-theme-toggle]').click
    chosen = page.evaluate_script('document.documentElement.dataset.theme')
    expect(chosen).not_to eq before
    page.refresh
    expect(page.evaluate_script('document.documentElement.dataset.theme')).to eq chosen
  end
end
