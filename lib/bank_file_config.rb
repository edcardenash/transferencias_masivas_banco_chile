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
    needle = normalize_name(name)
    return nil if needle.blank?

    # 1) Match exacto normalizado
    exact = banks.find do |b|
      normalize_name(b.name) == needle
    end
    return exact if exact

    # 2) Match por tokens (alias, nombres abreviados, etc.)
    needle_tokens = needle.split(" ")

    banks.each do |b|
      bank_normalized = normalize_name(b.name)
      bank_tokens     = bank_normalized.split(" ")

      # Caso típico: "estado" -> ["estado"] contra ["banco","estado"]
      # Matchea si TODOS los tokens del alias están contenidos en el nombre del banco
      if (needle_tokens - bank_tokens).empty?
        return b
      end
    end

    nil
  end

  def self.default_bank
    banks.find { |b| clean_rut(b.rut) == clean_rut("97.004.000-5") } ||
      Bank.new(name: "Banco de Chile", rut: "97.004.000-5")
  end

  def self.clean_rut(rut)
    rut.to_s.gsub(/[^0-9Kk]/, "").upcase
  end

  def self.normalize_name(str)
    s = str.to_s

    # Quitar tildes y caracteres especiales (áéíóúñ -> aeioun)
    s = ActiveSupport::Inflector.transliterate(s)

    # Minúsculas
    s = s.downcase

    # Quitar puntuación simple
    s = s.gsub(/[.,;]/, " ")

    # Colapsar espacios múltiples y recortar
    s = s.gsub(/\s+/, " ").strip

    s
  end
end
