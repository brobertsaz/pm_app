class AddPeopleToBoards < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :name, :string

    create_table :memberships do |t|
      t.references :board, null: false, foreign_key: true, index: false
      t.references :user, null: false, foreign_key: true
      t.datetime :created_at, null: false
      t.index %i[board_id user_id], unique: true
    end
    # Owners are members too, so one lookup answers who can see a board
    reversible { |to| to.up { execute 'INSERT INTO memberships (board_id, user_id, created_at) SELECT id, user_id, now() FROM boards' } }

    create_table :assignments do |t|
      t.references :card, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :user, null: false, foreign_key: true
      t.index %i[card_id user_id], unique: true
    end

    add_column :boards, :invite_token, :string
    add_column :boards, :invite_expires_at, :datetime
    add_index :boards, :invite_token, unique: true
  end
end
