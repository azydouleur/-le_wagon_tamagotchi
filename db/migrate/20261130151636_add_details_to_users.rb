class AddDetailsToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :tama_name, :string
    add_column :users, :email, :string
    add_column :users, :level, :integer
    add_column :users, :satisfaction, :decimal
    add_column :users, :xp, :integer
    add_column :users, :feeling, :string
  end
end
