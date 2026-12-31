class AddAuthorNameToComments < ActiveRecord::Migration[8.1]
  # Who wrote an imported comment; they have no account here
  def change = add_column(:comments, :author_name, :string)
end
