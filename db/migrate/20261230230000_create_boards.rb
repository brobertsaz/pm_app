class CreateBoards < ActiveRecord::Migration[8.1]
  def change
    create_table :boards do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.string :color, null: false, default: 'green'
      t.timestamps
    end

    create_table :lists do |t|
      t.references :board, null: false, foreign_key: true
      t.string :name, null: false
      t.integer :position, null: false
      # Cards in this list count as finished. At most one per board.
      t.boolean :done, null: false, default: false
      t.datetime :archived_at
      t.timestamps
      t.index :board_id, unique: true, where: 'done', name: 'index_lists_one_done_per_board'
    end

    create_table :cards do |t|
      t.references :list, null: false, foreign_key: true
      t.string :title, null: false
      t.text :description, null: false, default: ''
      t.date :due_on
      t.integer :position, null: false
      t.datetime :archived_at
      t.timestamps
      t.index :due_on
    end

    create_table :labels do |t|
      t.references :board, null: false, foreign_key: true
      t.string :name, null: false
      t.string :color, null: false
      t.timestamps
    end

    create_table :card_labels do |t|
      t.references :card, null: false, foreign_key: true, index: false
      t.references :label, null: false, foreign_key: true
      t.index %i[card_id label_id], unique: true
    end

    create_table :checklist_items do |t|
      t.references :card, null: false, foreign_key: true
      t.string :title, null: false
      t.boolean :done, null: false, default: false
      t.timestamps
    end

    create_table :comments do |t|
      t.references :card, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.text :body, null: false
      t.timestamps
    end
  end
end
