class AddColorToLists < ActiveRecord::Migration[8.1]
  def up
    add_column :lists, :color, :string
    # Same order as List::CYCLE
    execute <<~SQL
      UPDATE lists SET color = CASE WHEN done THEN 'green'
        ELSE (ARRAY['blue', 'violet', 'orange', 'teal', 'rose', 'yellow'])[position % 6 + 1] END
    SQL
    change_column_null :lists, :color, false
  end

  def down = remove_column(:lists, :color)
end
