class CreateLineageVersions < ActiveRecord::Migration[8.1]
  def change
    create_table :lineage_versions do |t|
      t.references :record, polymorphic: true, null: false
      t.timestamps
    end
  end
end
