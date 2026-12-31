class CreateMailServices < ActiveRecord::Migration[8.1]
  def change
    create_table :mail_services do |t|
      t.boolean :only, null: false, default: true, index: { unique: true } # there is one for the whole server
      t.string :host, null: false
      t.integer :port, null: false, default: 587
      t.string :username, null: false
      t.text :password, null: false
      t.string :sender, null: false
      t.string :url, null: false
      t.timestamps
    end
  end
end
