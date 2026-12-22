class AddRecipientLookupIndexes < ActiveRecord::Migration[7.1]
  def change
    add_index :recipients,
              [:payee_rut, :bank_name, :account_number],
              name: "index_recipients_on_payee_bank_account"
    add_index :recipients, :last_used_at
  end
end
