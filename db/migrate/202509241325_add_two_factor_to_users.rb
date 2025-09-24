# db/migrate/add_two_factor_to_users.rb
class AddTwoFactorToUsers < ActiveRecord::Migration[7.0]
    def change
      add_column :users, :two_factor_enabled, :boolean, default: false
      add_column :users, :two_factor_code, :string
      add_column :users, :two_factor_code_sent_at, :datetime
      add_column :users, :two_factor_code_expires_at, :datetime
      add_column :users, :two_factor_attempts, :integer, default: 0
    end
  end


