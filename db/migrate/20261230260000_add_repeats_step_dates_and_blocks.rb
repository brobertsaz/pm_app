class AddRepeatsStepDatesAndBlocks < ActiveRecord::Migration[8.1]
  def change
    add_column :cards, :repeats, :string
    # The finished card this one follows, so finishing can be undone
    add_reference :cards, :repeated_from, foreign_key: { to_table: :cards, on_delete: :nullify }
    add_column :checklist_items, :due_on, :date
    add_index :checklist_items, :due_on
    add_column :lists, :collapsed, :boolean, null: false, default: false

    create_table :card_blocks do |t|
      t.references :card, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.references :blocker, null: false, foreign_key: { to_table: :cards, on_delete: :cascade }
      t.index %i[card_id blocker_id], unique: true
    end
  end
end
