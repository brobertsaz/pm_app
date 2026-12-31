class AddTrelloDownload < ActiveRecord::Migration[8.1]
  def change
    # The short id in a card's Trello address, for fetching what the export leaves out
    add_column :cards, :trello_link, :string
    # Progress of that download
    add_column :boards, :trello_download, :jsonb

    reversible do |direction|
      direction.up do
        # Boards imported before this kept the address only in the description
        execute <<~'SQL'
          UPDATE cards SET trello_link = substring(description from 'From Trello\nhttps://trello\.com/c/(\w+)')
        SQL
      end
    end
  end
end
