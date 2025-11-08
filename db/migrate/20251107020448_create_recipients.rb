class CreateRecipients < ActiveRecord::Migration[7.1]
  def change
    create_table :recipients do |t|
      t.string :company_name
      t.string :payee_name
      t.string :payee_rut
      t.string :bank_name
      t.string :bank_rut
      t.string :account_type
      t.string :account_number
      t.string :email
      t.datetime :last_used_at

      t.timestamps
    end
  end
end
