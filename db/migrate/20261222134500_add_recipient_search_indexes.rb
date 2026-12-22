class AddRecipientSearchIndexes < ActiveRecord::Migration[7.1]
  def change
    add_index :recipients,
              "lower(payee_name) text_pattern_ops",
              name: "index_recipients_on_lower_payee_name"
    add_index :recipients,
              "regexp_replace(lower(payee_rut), '[^0-9k]', '', 'g') text_pattern_ops",
              name: "index_recipients_on_normalized_rut"
  end
end
