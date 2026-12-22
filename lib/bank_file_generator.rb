require_relative "bank_file_config"
require "bigdecimal"

class BankFileGenerator
  MAX_PER_FILE = 30
  DEFAULT_BANK_RUT = "97.004.000-5".freeze

  Transfer = Struct.new(
    :company_name,
    :payee_name,
    :payee_rut,
    :document_type,
    :document_number,
    :amount,
    :bank_name,
    :payee_account_type,
    :payee_account_number,
    :email,
    keyword_init: true
  )

  def self.generate_from_transfers(transfers)
    raise ArgumentError, "Máximo #{MAX_PER_FILE} transferencias por archivo" if transfers.size > MAX_PER_FILE

    lines = transfers.map do |t|
      build_line_from_transfer(t)
    end

    lines.join("\n") + "\n"
  end

  def self.build_line_from_transfer(t)
    company_cfg = BankFileConfig.find_company_by_name(t.company_name)
    raise "Company no encontrada para '#{t.company_name}'" unless company_cfg

    if t.bank_name.blank?
      # Si quieres, aquí sí puedes forzar Banco de Chile como default explícito
      bank_cfg = BankFileConfig.default_bank
    else
      bank_cfg = BankFileConfig.find_bank_by_name(t.bank_name)
      raise "Banco no configurado para '#{t.bank_name}'" if bank_cfg.nil?
    end

    company_rut    = company_cfg.rut
    charge_account = company_cfg.charge_account
    payee_rut      = t.payee_rut
    payee_name     = t.payee_name.to_s
    bank_rut       = bank_cfg.rut
    amount         = parse_amount(t.amount)
    email          = t.email.to_s

    payee_account_raw = t.payee_account_number.to_s
    concept_raw       = "#{t.document_type} #{t.document_number}".strip

    payee_account = sanitize_account(payee_account_raw)
    concept       = sanitize_text(concept_raw)
    subject_text  = concept

    bank_rut_clean     = clean_rut(bank_rut)
    default_bank_clean = clean_rut(DEFAULT_BANK_RUT)

    # TEC = Banco de Chile, TOB = otros bancos
    is_banco_chile  = (bank_rut_clean == default_bank_clean)
    operation_code  = is_banco_chile ? "TEC" : "TOB"
    account_type_code = is_banco_chile ? nil : map_account_type(t.payee_account_type)

    line = +""

    # 1) Tipo operación (1–3)
    line << operation_code

    # 2) RUT cliente (4–13, 10 dígitos, ceros)
    line << lpad(clean_rut(company_rut), 10, "0")

    # 3) Cuenta cargo (14–25, 12 dígitos, ceros)
    line << lpad(charge_account, 12, "0")

    # 4) RUT beneficiario (26–35, 10 dígitos, ceros)
    line << lpad(clean_rut(payee_rut), 10, "0")

    # 5) Nombre beneficiario (36–65, 30 chars, texto + '0')
    name_text = payee_name[0, 30] || ""
    line << name_text.ljust(30, " ")

    # 6) Cuenta beneficiario (66–83, 18 chars, texto + espacios)
    line << payee_account[0, 18].ljust(18, " ")

    # 7) RUT banco beneficiario (84–93, 10 dígitos, ceros)
    line << lpad(bank_rut_clean, 10, "0")

    # 8) Monto (94–104, 11 dígitos, ceros)
    line << lpad(amount, 11, "0")

    # 9) Abono inmediato (105, 1 espacio)
    line << " "

    # 10) Motivo transferencia (106–135, 30 chars, texto + '0')
    concept_text = concept[0, 30] || ""
    line << concept_text
    line << " " * (30 - concept_text.length)

    # 11) Notificación email (136, 1) – SIEMPRE "1"
    line << "1"

    # 12) Asunto email (137–166, 30 chars, igual a concept, texto + '0')
    subject_trimmed = subject_text[0, 30] || ""
    line << subject_trimmed
    line << " " * (30 - subject_trimmed.length)

    # 13) Email (167–216, 50 chars, texto + espacios)
    line << email[0, 50].ljust(50, " ")

    # Hasta aquí, SIEMPRE vamos en 216 chars (layout TEF que ya sabemos que el banco acepta)
    expected_length = 216

    # Para TOB (otros bancos): agregamos el tipo de cuenta
    unless is_banco_chile
      line << account_type_code  # 217–219 (CTD/JUV)
      expected_length = 219
    end

    unless line.length == expected_length
      raise "Línea con largo incorrecto: #{line.length} (esperado #{expected_length})"
    end

    line
  end



  # Helpers

  def self.clean_rut(rut)
    rut.to_s.gsub(/[^0-9Kk]/, "").upcase
  end

  def self.lpad(value, length, char)
    s = value.to_s
    s = s[-length..] if s.length > length
    s.rjust(length, char)
  end

  def self.parse_amount(value)
    amount = BigDecimal(value.to_s)
    unless amount.finite? && amount.positive? && amount.frac.zero? && amount <= 99_999_999_999
      raise ArgumentError, "El monto debe ser un entero positivo."
    end

    amount.to_i
  rescue ArgumentError
    raise ArgumentError, "El monto debe ser un entero positivo."
  end

  def self.sanitize_account(raw)
    raw.to_s.gsub(/\D/, "")
  end

  def self.sanitize_text(raw)
    s = raw.to_s
    s = ActiveSupport::Inflector.transliterate(s)
    s.gsub(/[^A-Za-z0-9 ]/, "")
  end

  def self.map_account_type(raw)
    v = raw.to_s.strip.downcase
    case v
    when "corriente", "cta corriente", "cuenta corriente", "ctd"
      "CTD"
    when "vista", "cuenta vista", "chequera electronica", "juv"
      "JUV"
    else
      return "CTD" if v.blank?

      raise ArgumentError, "Tipo de cuenta no reconocido."
    end
  end
end
