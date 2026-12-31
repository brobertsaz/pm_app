class AddSlackAndMentions < ActiveRecord::Migration[8.1]
  def up
    create_table :slack_services do |t|
      t.boolean :only, null: false, default: true, index: { unique: true } # there is one for the whole server
      t.text :token, null: false
      t.string :team, null: false
      t.string :url, null: false
      t.timestamps
    end
    change_table :boards, bulk: true do |t|
      t.string :slack_channel
      t.string :slack_channel_name
    end
    add_column :users, :slack_about, :string, array: true, null: false, default: []
    change_column_default :users, :text_about, %w[assigned mention comment due]
    # Whoever hears about comments would expect to hear when one names them
    %w[text email].each { |way| execute "UPDATE users SET #{way}_about = array_append(#{way}_about, 'mention') WHERE 'comment' = ANY(#{way}_about)" }
  end

  def down
    %w[text email].each { |way| execute "UPDATE users SET #{way}_about = array_remove(#{way}_about, 'mention')" }
    change_column_default :users, :text_about, %w[assigned comment due]
    remove_column :users, :slack_about
    change_table(:boards, bulk: true) { |t| t.remove :slack_channel, :slack_channel_name }
    drop_table :slack_services
  end
end
