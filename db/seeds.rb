# This file should contain all the record creation needed to seed the database with its default values.
# The data can then be loaded with the rails db:seed command (or created alongside the database with db:setup).
#
# Examples:
#
#   movies = Movie.create([{ name: 'Star Wars' }, { name: 'Lord of the Rings' }])
#   Character.create(name: 'Luke', movie: movies.first)

# Demo workspace for local development: sign in as demo@example.com / demo-password.
# Only ever adds the demo user's own records; re-running does nothing once they exist.
if Rails.env.development? && !User.exists?(email: 'demo@example.com')
  # letter_opener would otherwise open a browser tab per created record.
  ActionMailer::Base.perform_deliveries = false

  ActiveRecord::Base.transaction do
    demo = User.create!(email: 'demo@example.com', password: 'demo-password')
    today = Date.current

    {
      ['Kitchen remodel', 'New cabinets, counters and lighting before the holidays.', 'In Progress', 'High', 40] => [
        ['Order cabinets', 'Done', 'High', -12],
        ['Confirm counter measurements', 'In Progress', 'High', -2],
        ['Book the electrician', 'To Do', 'High', 0],
        ['Pick backsplash tile', 'To Do', 'Medium', 4],
        ['Schedule final inspection', 'To Do', 'Low', 35]
      ],
      ['Website refresh', 'Rewrite the home page and move to the new host.', 'In Progress', 'Medium', 21] => [
        ['Collect current page copy', 'Done', 'Medium', -6],
        ['Draft new home page', 'In Progress', 'Medium', 2],
        ['Move DNS to new host', 'To Do', 'High', 12],
        ['Check forms on mobile', 'To Do', 'Low', nil]
      ],
      ['Family reunion', 'Plan the summer weekend at the lake.', 'Not Started', 'Low', 150] => [
        ['Reserve the pavilion', 'To Do', 'Medium', 20],
        ['Send save-the-dates', 'To Do', 'Low', 45]
      ]
    }.each do |(name, description, status, priority, due_in), tasks|
      project = demo.projects.create!(name: name, description: description, status: status,
                                      priority: priority, due_date: today + due_in)
      tasks.each_with_index do |(title, task_status, task_priority, task_due), position|
        project.tasks.create!(title: title, status: task_status, priority: task_priority, user: demo,
                              due_date: task_due && today + task_due, position: position)
      end
    end
  end
end
