require 'rails_helper'

RSpec.describe BankFileGenerator do
  let(:company) do
    BankFileConfig::Company.new(
      name: "Empresa",
      rut: "12345678-5",
      charge_account: "1234567890"
    )
  end
  let(:chile_bank) { BankFileConfig::Bank.new(name: "Banco de Chile", rut: "97.004.000-5") }
  let(:external_bank) { BankFileConfig::Bank.new(name: "Banco Ejemplo", rut: "11.111.111-1") }

  before do
    allow(BankFileConfig).to receive(:find_company_by_name).with("Empresa").and_return(company)
    allow(BankFileConfig).to receive(:find_bank_by_name) do |name|
      name == "Banco de Chile" ? chile_bank : external_bank
    end
  end

  it "preserves the accepted 216-character TEC record layout" do
    line = BankFileGenerator.build_line_from_transfer(transfer(bank_name: "Banco de Chile"))

    expect(line.length).to eq(216)
  end

  it "preserves the accepted 219-character TOB record layout" do
    line = BankFileGenerator.build_line_from_transfer(transfer(bank_name: "Banco Ejemplo"))

    expect(line.length).to eq(219)
  end

  it "does not change the TEC layout when account type is not used" do
    line = BankFileGenerator.build_line_from_transfer(
      transfer(bank_name: "Banco de Chile", account_type: "desconocido")
    )

    expect(line.length).to eq(216)
  end

  it "rejects amounts that are not positive whole numbers" do
    expect do
      BankFileGenerator.build_line_from_transfer(
        transfer(bank_name: "Banco de Chile", amount: "100.50")
      )
    end.to raise_error(ArgumentError, "El monto debe ser un entero positivo.")
  end

  it "rejects a zero amount" do
    expect do
      BankFileGenerator.parse_amount(0)
    end.to raise_error(ArgumentError, "El monto debe ser un entero positivo.")
  end

  it "rejects amounts wider than the bank file field" do
    expect do
      BankFileGenerator.parse_amount(100_000_000_000)
    end.to raise_error(ArgumentError, "El monto debe ser un entero positivo.")
  end

  it "rejects an unrecognized external-bank account type" do
    expect do
      BankFileGenerator.build_line_from_transfer(
        transfer(bank_name: "Banco Ejemplo", account_type: "ahorro")
      )
    end.to raise_error(ArgumentError, "Tipo de cuenta no reconocido.")
  end

  def transfer(bank_name:, amount: 1000, account_type: "corriente")
    BankFileGenerator::Transfer.new(
      company_name: "Empresa",
      payee_name: "Beneficiario",
      payee_rut: "12345678-5",
      document_type: "FAC",
      document_number: "1",
      amount: amount,
      bank_name: bank_name,
      payee_account_type: account_type,
      payee_account_number: "123456789",
      email: "beneficiario@example.com"
    )
  end
end
