# The landing page sends people to the code now
class DropWaitlistEntries < ActiveRecord::Migration[8.1]
  def change
    drop_table :waitlist_entries do |t|
      t.string :email, null: false, index: { unique: true }
      t.datetime :created_at, null: false
    end
  end
end
