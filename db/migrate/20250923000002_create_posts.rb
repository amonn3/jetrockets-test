class CreatePosts < ActiveRecord::Migration[7.2]
  def change
    create_table :posts do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.text :body, null: false
      t.inet :ip, null: false

      t.integer :ratings_count, null: false, default: 0
      t.integer :ratings_sum, null: false, default: 0

      t.timestamps
    end

    add_index :posts, :ip
  end
end
