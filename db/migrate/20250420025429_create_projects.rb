class CreateProjects < ActiveRecord::Migration[8.0]
  def change
    create_table :projects do |t|
      t.text :prompt
      t.string :status
      t.string :slug
      t.string :directory
      t.string :zip_path
      t.string :github_url

      t.timestamps
    end
  end
end
