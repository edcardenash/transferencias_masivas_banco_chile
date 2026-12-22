class CreateTransfers < ActiveRecord::Migration[7.1]
  def change
    create_table :transfers do |t|
      t.references :recipient, null: false, foreign_key: true
      t.string :company_name, null: false
      t.string :document_type, null: false
      t.string :document_number, null: false
      t.decimal :amount, precision: 12, scale: 0, null: false

      t.timestamps
    end

    add_index :transfers, :company_name
  end
end
