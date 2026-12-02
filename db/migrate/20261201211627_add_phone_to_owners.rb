class AddPhoneToOwners < ActiveRecord::Migration[8.0]
  def change
    add_column :owners, :phone, :string
  end
end
