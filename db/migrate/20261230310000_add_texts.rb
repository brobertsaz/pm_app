class AddTexts < ActiveRecord::Migration[8.1]
  def change
    # Whoever runs the server: its first account
    add_column :users, :admin, :boolean, null: false, default: false
    reversible { |to| to.up { execute 'UPDATE users SET admin = true WHERE id = (SELECT MIN(id) FROM users)' } }

    create_table :text_services do |t|
      t.boolean :only, null: false, default: true, index: { unique: true } # there is one for the whole server
      t.string :account_sid, null: false
      t.text :auth_token, null: false
      t.string :sender, null: false
      t.timestamps
    end

    create_table :phones do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.string :number, null: false
      t.string :time_zone
      t.string :code_digest
      t.datetime :code_sent_at
      t.integer :code_tries, null: false, default: 0
      t.datetime :confirmed_at
      t.boolean :on_assigned, :on_comment, :on_due, null: false, default: true
      t.date :due_sent_on
      t.timestamps
    end
  end
end
