require "zip"
require "bank_file_generator"
require "bank_file_config"

class SelectedTransfersToBankFiles
  Download = Struct.new(:content, :filename, :content_type, keyword_init: true)

  class GenerationError < StandardError; end

  def self.generate(transfers)
    raise GenerationError, "Selecciona al menos una transferencia." if transfers.empty?

    files = transfers.group_by(&:company_name).flat_map do |company_name, company_transfers|
      company = BankFileConfig.find_company_by_name(company_name)
      raise GenerationError, "La empresa '#{company_name}' ya no está configurada." unless company

      chunks = company_transfers.each_slice(BankFileGenerator::MAX_PER_FILE).to_a
      chunks.each_with_index.map do |chunk, index|
        bank_transfers = chunk.map { |transfer| to_bank_file_transfer(transfer, company.name) }
        content = BankFileGenerator.generate_from_transfers(bank_transfers)
        filename = text_filename(company, index, chunks.size)
        [filename, content]
      end
    end

    if files.one?
      Download.new(
        content: files.first.last,
        filename: files.first.first,
        content_type: "text/plain; charset=utf-8"
      )
    else
      Download.new(
        content: zip_files(files),
        filename: "transferencias_#{Time.zone.today.strftime('%Y%m%d')}.zip",
        content_type: "application/zip"
      )
    end
  rescue ArgumentError, RuntimeError => error
    raise GenerationError, error.message
  end

  def self.to_bank_file_transfer(transfer, company_name)
    recipient = transfer.recipient
    BankFileGenerator::Transfer.new(
      company_name: company_name,
      payee_name: recipient.payee_name,
      payee_rut: recipient.payee_rut,
      document_type: transfer.document_type,
      document_number: transfer.document_number,
      amount: transfer.amount,
      bank_name: recipient.bank_name,
      payee_account_type: recipient.account_type,
      payee_account_number: recipient.account_number,
      email: recipient.email
    )
  end
  private_class_method :to_bank_file_transfer

  def self.text_filename(company, index, total)
    company_slug = ActiveSupport::Inflector.parameterize(company.name, separator: "_")
    company_rut = BankFileConfig.clean_rut(company.rut)
    part = total > 1 ? "_parte_#{index + 1}" : ""
    "transferencias_#{company_slug}_#{company_rut}_#{Time.zone.today.strftime('%Y%m%d')}#{part}.txt"
  end
  private_class_method :text_filename

  def self.zip_files(files)
    buffer = Zip::OutputStream.write_buffer do |zip|
      files.each do |filename, content|
        zip.put_next_entry(filename)
        zip.write(content)
      end
    end
    buffer.string
  end
  private_class_method :zip_files
end
