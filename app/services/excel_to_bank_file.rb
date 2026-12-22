require "roo"
require "zip"
require "bank_file_generator"
require "bank_file_config"

class ExcelToBankFile
  class ProcessingError < StandardError; end

  def self.generate(io_or_path)
    sheet = open_sheet(io_or_path)
    transfers = []
    recipient_attributes = []
    last_row = sheet.last_row.to_i

    (1..last_row).each do |row_index|
      row = sheet.row(row_index)
      next if row.all?(&:blank?)
      next if row_index == 1 && header_row?(row)

      transfer, attributes = build_row(row, row_index)
      transfers << transfer
      recipient_attributes << attributes
    end

    raise ProcessingError, "El Excel no contiene filas de datos válidas." if transfers.empty?
    if transfers.size > BankFileGenerator::MAX_PER_FILE
      raise ProcessingError, "El archivo supera el máximo de #{BankFileGenerator::MAX_PER_FILE} transferencias."
    end

    content = BankFileGenerator.generate_from_transfers(transfers)

    Recipient.transaction do
      recipient_attributes.each do |attributes|
        recipient = Recipient.find_or_initialize_by(
          payee_rut: attributes[:payee_rut],
          bank_name: attributes[:bank_name],
          account_number: attributes[:account_number]
        )
        recipient.assign_attributes(attributes)
        recipient.save!
      end
    end

    content
  rescue ActiveRecord::RecordInvalid => error
    raise ProcessingError, "No se pudo guardar un destinatario: #{error.record.errors.full_messages.to_sentence}"
  end

  def self.open_sheet(io_or_path)
    Roo::Spreadsheet.open(io_or_path).sheet(0)
  rescue Roo::Error, Zip::Error, ArgumentError, IndexError
    raise ProcessingError, "No se pudo leer el Excel. Verifica que sea un archivo .xlsx o .xls válido."
  end
  private_class_method :open_sheet

  def self.header_row?(row)
    row[2].to_s.downcase.include?("rut")
  end
  private_class_method :header_row?

  def self.build_row(row, row_index)
    company_name, payee_name, payee_rut, document_type, document_number,
      raw_amount, bank_name, account_type, account_number, email = row.first(10)

    required_fields = {
      "empresa" => company_name,
      "nombre del beneficiario" => payee_name,
      "RUT del beneficiario" => payee_rut,
      "banco" => bank_name,
      "número de cuenta" => account_number
    }
    missing_field = required_fields.find { |_name, value| value.blank? }&.first
    raise ProcessingError, "Fila #{row_index}: falta #{missing_field}." if missing_field

    normalized_rut = BankFileConfig.clean_rut(payee_rut)
    unless normalized_rut.match?(/\A\d{7,8}[0-9K]\z/)
      raise ProcessingError, "Fila #{row_index}: el RUT del beneficiario no tiene un formato válido."
    end

    company = BankFileConfig.find_company_by_name(company_name)
    raise ProcessingError, "Fila #{row_index}: empresa no configurada." unless company

    bank = BankFileConfig.find_bank_by_name(bank_name)
    raise ProcessingError, "Fila #{row_index}: banco no configurado." unless bank

    amount = BankFileGenerator.parse_amount(raw_amount)
    sanitized_account = BankFileGenerator.sanitize_account(account_number)
    unless account_number.to_s.match?(/\A[0-9.\-\s]+\z/) && sanitized_account.present?
      raise ProcessingError, "Fila #{row_index}: el número de cuenta solo puede contener dígitos, puntos o guiones."
    end

    is_chile_bank = BankFileConfig.clean_rut(bank.rut) == BankFileGenerator.clean_rut(BankFileGenerator::DEFAULT_BANK_RUT)
    if !is_chile_bank && account_type.present?
      BankFileGenerator.map_account_type(account_type)
    end

    attributes = {
      company_name: company_name,
      payee_name: payee_name,
      payee_rut: payee_rut.to_s.strip,
      bank_name: bank_name.to_s.strip,
      bank_rut: bank.rut,
      account_type: account_type,
      account_number: account_number.to_s.strip,
      email: email,
      last_used_at: Time.current
    }
    recipient = Recipient.new(attributes)
    unless recipient.valid?
      raise ProcessingError, "Fila #{row_index}: #{recipient.errors.full_messages.to_sentence}."
    end

    transfer = BankFileGenerator::Transfer.new(
      company_name: company_name,
      payee_name: payee_name,
      payee_rut: payee_rut,
      document_type: document_type,
      document_number: document_number,
      amount: amount,
      bank_name: bank_name,
      payee_account_type: account_type,
      payee_account_number: account_number,
      email: email
    )

    [transfer, attributes]
  rescue ArgumentError => error
    raise ProcessingError, "Fila #{row_index}: #{error.message}"
  end
  private_class_method :build_row
end
