RSpec.describe 'Boards in a browser' do
  # Chrome covers the page with a warning when a password it knows to be leaked is typed in, like "password"
  let(:password) { 'wobbly-lime-7291-shelf' }
  let!(:olive) { User.create!(email: 'olive@example.com', password:, name: 'Olive') }
  let(:board) { olive.owned_boards.create!(name: 'Kitchen') }
  let(:todo) { board.lists.find_by!(name: 'To do') }

  def column(name) = find('section.list', text: /\A#{name}/)
  def cards(name) = column(name).all('.card a').map(&:text)

  # By hand, since Devise's sign_in goes to whichever browser asks for a page next
  def log_in(person)
    visit '/users/sign_in'
    fill_in 'user[email]', with: person.email
    fill_in 'user[password]', with: password
    find('[name=commit]').click
    expect(page).to have_no_current_path('/users/sign_in')
  end

  # The page changes before the server has saved it
  def eventually(expected)
    saved = nil
    50.times do
      break if (saved = yield) == expected

      sleep 0.1
    end
    expect(saved).to eq expected
  end

  def expect_saved(list, titles) = eventually(titles) { board.lists.find_by!(name: list).cards.active.order(:position).pluck(:title) }

  # With pauses, because Sortable looks where the pointer is only every 50 ms
  def drag(from, to, right: 0, down: 5)
    page.driver.browser.action.click_and_hold(from.native).move_by(10, 10).pause(duration: 0.1).move_to(to.native, right, down).pause(duration: 0.3).release.perform
  end

  it 'goes from signing in to a finished card' do
    log_in olive
    fill_in 'Board name', with: 'Garden'
    click_on 'Create board'
    within(column('To do')) do
      click_on 'Add a card'
      find('textarea').send_keys('Dig', :enter, 'Plant', :enter)
      expect(page).to have_css('.card', count: 2)
    end
    click_on 'Dig'
    within('dialog') do
      fill_in 'Description', with: 'Two feet down'
      click_on 'Mark done'
    end
    find('dialog').send_keys(:escape)
    expect(page).to have_no_css('dialog')
    expect(column('Done')).to have_link('Dig')
    page.refresh
    expect(column('Done')).to have_link('Dig')
    expect(Card.find_by!(title: 'Dig').description).to eq 'Two feet down'
  end

  it 'moves cards and lists by dragging' do
    %w[Tile Paint Sink].each { |title| todo.add_card!(title:) }
    sign_in olive
    visit "/boards/#{board.id}"
    drag(find('.card', text: 'Tile'), column('Doing').find('.cards'))
    expect(column('Doing')).to have_link('Tile')
    expect_saved('Doing', ['Tile'])
    drag(find('.card', text: 'Sink'), find('.card', text: 'Paint'), down: -12)
    expect_saved('To do', %w[Sink Paint])
    expect(cards('To do')).to eq %w[Sink Paint]
    drag(column('Done').find('h2'), column('To do'), right: -120, down: 0)
    eventually('Done') { board.lists.active.order(:position).first.name }
  end

  it 'leaves nothing behind when a card wobbles into place', :motion do
    %w[Tile Paint].each { |title| todo.add_card!(title:) }
    sign_in olive
    visit "/boards/#{board.id}"
    page.execute_script("new MutationObserver(() => { if (document.querySelector('.carried.landing')) window.flew = true }).observe(document.body, { subtree: true, childList: true, attributes: true })")
    drag(find('.card', text: 'Tile'), column('Doing').find('.cards'))
    eventually(true) { page.evaluate_script('window.flew') }
    expect(page).to have_no_css('.carried', wait: 5)
    expect(column('Doing').find('.card')[:style]).not_to include 'opacity: 0'
    expect_saved('Doing', ['Tile'])
  end

  it 'shows two people each other’s changes, without taking what one is writing' do
    max = User.create!(email: 'max@example.com', password:, name: 'Max')
    board.add_person!(max)
    todo.add_card!(title: 'Paint', description: 'White')
    [olive, max].each do |person|
      using_session(person.name) do
        log_in person
        visit "/boards/#{board.id}"
        expect(page).to have_link('Paint')
      end
    end

    using_session('Max') do
      click_on 'Paint'
      expect(page).to have_field('Description', with: 'White')
      fill_in 'Description', with: 'Max is still writing'
    end
    using_session('Olive') do
      click_on 'Paint'
      fill_in 'New comment', with: 'Which white?'
      click_on 'Post'
      fill_in 'Description', with: 'Off-white'
      fill_in 'Title', with: 'Paint walls'
      find('dialog').send_keys(:escape)
    end
    using_session('Max') do
      expect(page).to have_css('.comment', text: 'Which white?')
      expect(page).to have_field('Title', with: 'Paint walls')
      expect(page).to have_text('Someone else changed this while you were writing')
      expect(page).to have_field('Description', with: 'Max is still writing')
      click_on 'Use theirs'
      expect(page).to have_field('Description', with: 'Off-white')
    end

    using_session('Olive') do
      click_on 'People'
      click_on 'Remove Max'
      click_on 'Remove'
      expect(page).to have_no_button('Remove Max')
    end
    using_session('Max') { expect(page).to have_current_path('/boards', wait: 10) }
  end

  it 'moves a card to another day on the calendar' do
    card = todo.add_card!(title: 'Paint', due_on: Date.current.beginning_of_month + 9)
    sign_in olive
    visit '/calendar'
    to = Date.current.beginning_of_month + 10
    drag(find('.entry', text: 'Paint'), find("[data-day='#{to}']"))
    expect(page).to have_text("Moved to #{to.strftime('%b %-d')}")
    eventually(to) { card.reload.due_on }
    click_on 'Undo'
    expect(page).to have_css("[data-day='#{to - 1}'] .entry", text: 'Paint')
  end

  it 'finishes a card from Today and takes that back' do
    todo.add_card!(title: 'Paint', due_on: Date.current)
    sign_in olive
    visit '/'
    find('.tick', text: 'Paint').click
    expect(page).to have_text('Done: Paint')
    click_on 'Undo'
    expect(page).to have_css('.due-card', text: 'Paint')
    expect_saved('To do', ['Paint'])
  end
end
