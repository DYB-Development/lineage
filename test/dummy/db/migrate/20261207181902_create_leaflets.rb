class CreateLeaflets < ActiveRecord::Migration[8.1]
  def change
    create_table :leaflets do |t|
      t.string :title

      t.timestamps
    end
  end
end
