# app/services/excel_to_bank_file.rb
require "roo"
require "bank_file_generator"
require "bank_file_config"

class ExcelToBankFile
  def self.generate(io_or_path)
    xlsx  = Roo::Spreadsheet.open(io_or_path)
    sheet = xlsx.sheet(0)

    transfers = []

    header = sheet.row(1)
    Rails.logger.info("Header Excel (fila 1): #{header.inspect}")

    (1..sheet.last_row).each do |row_index|
      row = sheet.row(row_index)
      # row[0] = A, row[1] = B, ..., row[9] = J

      company_name          = row[0]
      payee_name            = row[1]
      payee_rut             = row[2]
      document_type         = row[3]
      document_number       = row[4]
      amount                = row[5]
      bank_name             = row[6]
      payee_account_type    = row[7]
      payee_account_number  = row[8]
      email                 = row[9]

      # 1) Saltar filas totalmente vacías
      if [company_name, payee_name, payee_rut, document_type,
          document_number, amount, bank_name, payee_account_type,
          payee_account_number, email].all?(&:blank?)
        Rails.logger.info("Fila #{row_index}: vacía, se salta")
        next
      end

      # 2) Saltar filas de encabezado:
      # si el RUT beneficiario no tiene ningún dígito, claramente no es un RUT real.
      if BankFileConfig.clean_rut(payee_rut).blank?
        Rails.logger.info("Fila #{row_index}: parece encabezado (payee_rut='#{payee_rut}'), se salta")
        next
      end

      # Persistir/actualizar destinatario
      recipient = Recipient.find_or_initialize_by(
        payee_rut:      payee_rut.to_s.strip,
        bank_name:      bank_name.to_s.strip,
        account_number: payee_account_number.to_s.strip
      )

      recipient.company_name = company_name
      recipient.payee_name   = payee_name
      recipient.email        = email
      recipient.bank_rut     = BankFileConfig.find_bank_by_name(bank_name)&.rut
      recipient.account_type = payee_account_type
      recipient.last_used_at = Time.current
      recipient.save!

      transfers << BankFileGenerator::Transfer.new(
        company_name:          company_name,
        payee_name:            payee_name,
        payee_rut:             payee_rut,
        document_type:         document_type,
        document_number:       document_number,
        amount:                amount,
        bank_name:             bank_name,
        payee_account_type:    payee_account_type,
        payee_account_number:  payee_account_number,
        email:                 email
      )
    end

    if transfers.empty?
      raise "El Excel no tiene filas de datos válidas (todas eran vacías o encabezados)."
    end

    BankFileGenerator.generate_from_transfers(transfers)
  end
end
