# lib/bank_file_config.rb
require "json"

module BankFileConfig
  Company = Struct.new(:name, :rut, :charge_account, keyword_init: true)
  Bank    = Struct.new(:name, :rut,          keyword_init: true)

  def self.companies
    @companies ||= begin
      raw = ENV["BANK_FILE_COMPANIES"]
      raw = "[]" if raw.nil? || raw.strip.empty?

      begin
        JSON.parse(raw, symbolize_names: true).map { |h| Company.new(h) }
      rescue JSON::ParserError => e
        Rails.logger.error("BANK_FILE_COMPANIES inválido: #{e.message} - raw='#{raw}'")
        []
      end
    end
  end

  def self.banks
    @banks ||= begin
      raw = ENV["BANK_FILE_BANKS"]
      raw = "[]" if raw.nil? || raw.strip.empty?

      begin
        JSON.parse(raw, symbolize_names: true).map { |h| Bank.new(h) }
      rescue JSON::ParserError => e
        Rails.logger.error("BANK_FILE_BANKS inválido: #{e.message} - raw='#{raw}'")
        []
      end
    end
  end

  def self.find_company_by_name(name)
    companies.find { |c| c.name.casecmp?(name.to_s.strip) }
  end

  def self.find_bank_by_name(name)
    banks.find { |b| b.name.casecmp?(name.to_s.strip) }
  end

  def self.default_bank
    banks.find { |b| clean_rut(b.rut) == clean_rut("97.004.000-5") } ||
      Bank.new(name: "Banco de Chile", rut: "97.004.000-5")
  end

  def self.clean_rut(rut)
    rut.to_s.gsub(/[^0-9Kk]/, "").upcase
  end
end
