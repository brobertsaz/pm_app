# Demo boards for local development: sign in as demo@example.com / demo-password.
if Rails.env.development? && !User.exists?(email: 'demo@example.com')
  ActiveRecord::Base.transaction do
    demo = User.create!(email: 'demo@example.com', password: 'demo-password')
    today = Date.current

    {
      ['Kitchen remodel', 'orange'] => {
        'To do' => [['Book the electrician', 0], ['Pick backsplash tile', 4], ['Schedule final inspection', 35]],
        'Doing' => [['Confirm counter measurements', -2]],
        'Done' => [['Order cabinets', -12]]
      },
      ['Website refresh', 'blue'] => {
        'To do' => [['Move DNS to new host', 12], ['Check forms on mobile', nil]],
        'Doing' => [['Draft new home page', 2]],
        'Done' => [['Collect current page copy', -6]]
      },
      ['Family reunion', 'violet'] => {
        'To do' => [['Reserve the pavilion', 20], ['Send save-the-dates', 45]]
      }
    }.each do |(name, color), lists|
      board = demo.owned_boards.create!(name:, color:)
      lists.each do |list_name, cards|
        list = board.lists.find_by!(name: list_name)
        cards.each { |title, due_in| list.add_card!(title:, due_on: due_in && (today + due_in)) }
      end
    end

    kitchen = demo.boards.find_by!(name: 'Kitchen remodel')
    labels = [%w[Contractor teal], %w[Shopping yellow], %w[Permit rose]].map { |name, color| kitchen.labels.create!(name:, color:) }
    kitchen.cards.find_by!(title: 'Book the electrician').card_labels.create!(label: labels[0])
    kitchen.cards.find_by!(title: 'Schedule final inspection').card_labels.create!(label: labels[2])
    tile = kitchen.cards.find_by!(title: 'Pick backsplash tile')
    tile.card_labels.create!(label: labels[1])
    [['Measure the wall', true], ['Order samples', true], ['Choose a grout colour', false]].each { |title, done| tile.checklist_items.create!(title:, done:) }
  end
end
