class AddProgress < ActiveRecord::Migration[8.1]
  def change
    change_table :cards, bulk: true do |t|
      t.integer :points
      t.datetime :entered_list_at # empty for cards that were there before this was kept
    end
    change_table :boards, bulk: true do |t|
      t.boolean :uses_points, null: false, default: false
      t.date :target_on
      t.datetime :target_set_at
      t.datetime :progress_from, null: false, default: -> { 'CURRENT_TIMESTAMP' } # for boards that exist already, now
    end
    create_table :past_estimates do |t|
      t.references :card, null: false, foreign_key: true
      t.integer :points, null: false
      t.datetime :created_at, null: false
    end
  end
end
