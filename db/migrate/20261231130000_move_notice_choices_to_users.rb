# What people hear about belongs to them, not to their phone number, now that there is more than one way to hear
class MoveNoticeChoicesToUsers < ActiveRecord::Migration[8.1]
  def up
    change_table :users, bulk: true do |t|
      t.string :email_about, array: true, null: false, default: []
      t.string :text_about, array: true, null: false, default: %w[assigned comment due]
      t.string :time_zone
      t.date :due_notified_on
    end
    execute <<~SQL.squish
      UPDATE users SET time_zone = phones.time_zone, due_notified_on = phones.due_sent_on,
        text_about = array_remove(ARRAY[CASE WHEN on_assigned THEN 'assigned' END, CASE WHEN on_comment THEN 'comment' END, CASE WHEN on_due THEN 'due' END]::varchar[], NULL)
      FROM phones WHERE phones.user_id = users.id
    SQL
    change_table(:phones, bulk: true) { |t| t.remove :on_assigned, :on_comment, :on_due, :time_zone, :due_sent_on }
  end

  def down
    change_table :phones, bulk: true do |t|
      t.boolean :on_assigned, :on_comment, :on_due, null: false, default: true
      t.string :time_zone
      t.date :due_sent_on
    end
    execute <<~SQL.squish
      UPDATE phones SET time_zone = users.time_zone, due_sent_on = users.due_notified_on,
        on_assigned = 'assigned' = ANY(text_about), on_comment = 'comment' = ANY(text_about), on_due = 'due' = ANY(text_about)
      FROM users WHERE phones.user_id = users.id
    SQL
    change_table(:users, bulk: true) { |t| t.remove :email_about, :text_about, :time_zone, :due_notified_on }
  end
end
