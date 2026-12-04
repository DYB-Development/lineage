class AddAuthorIdToArticles < ActiveRecord::Migration[8.1]
  def change
    add_column :articles, :author_id, :integer
  end
end
