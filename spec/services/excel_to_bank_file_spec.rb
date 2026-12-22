require 'rails_helper'

RSpec.describe ExcelToBankFile do
  let(:company) do
    BankFileConfig::Company.new(
      name: "Empresa",
      rut: "12345678-5",
      charge_account: "1234567890"
    )
  end
  let(:bank) { BankFileConfig::Bank.new(name: "Banco Ejemplo", rut: "11.111.111-1") }
  let(:header_row) do
    ["Empresa", "Nombre", "RUT beneficiario", "Documento", "Número", "Monto",
     "Banco", "Tipo de cuenta", "Cuenta", "Email"]
  end
  let(:valid_row) do
    ["Empresa", "Beneficiario", "12345678-5", "FAC", "1", 1000,
     "Banco Ejemplo", "corriente", "123456789", "beneficiario@example.com"]
  end
  let(:sheet) { double("sheet", last_row: rows.length) }
  let(:spreadsheet) { double("spreadsheet", sheet: sheet) }
  let(:rows) { [header_row, valid_row] }

  before do
    rows.each_with_index do |row, index|
      allow(sheet).to receive(:row).with(index + 1).and_return(row)
    end
    allow(Roo::Spreadsheet).to receive(:open).with("fake.xlsx").and_return(spreadsheet)
    allow(BankFileConfig).to receive(:find_company_by_name).with("Empresa").and_return(company)
    allow(BankFileConfig).to receive(:find_bank_by_name).with("Banco Ejemplo").and_return(bank)
  end

  it "generates the file and persists recipients after successful generation" do
    content = described_class.generate("fake.xlsx")

    expect(content).to end_with("\n")
    expect(Recipient.count).to eq(1)
  end

  it "does not persist earlier valid rows when a later row is invalid" do
    invalid_row = valid_row.dup
    invalid_row[5] = "not an amount"
    allow(sheet).to receive(:last_row).and_return(3)
    allow(sheet).to receive(:row).with(3).and_return(invalid_row)

    expect do
      described_class.generate("fake.xlsx")
    end.to raise_error(ExcelToBankFile::ProcessingError, /Fila 3/)
    expect(Recipient.count).to eq(0)
  end

  it "rejects account values containing non-numeric characters" do
    invalid_row = valid_row.dup
    invalid_row[8] = "ABC123"
    allow(sheet).to receive(:last_row).and_return(3)
    allow(sheet).to receive(:row).with(3).and_return(invalid_row)

    expect do
      described_class.generate("fake.xlsx")
    end.to raise_error(ExcelToBankFile::ProcessingError, /Fila 3.*número de cuenta/)
    expect(Recipient.count).to eq(0)
  end

  it "does not persist recipients when bank-file generation fails" do
    allow(BankFileGenerator).to receive(:generate_from_transfers).and_raise(RuntimeError, "generation failed")

    expect do
      described_class.generate("fake.xlsx")
    end.to raise_error(RuntimeError, "generation failed")
    expect(Recipient.count).to eq(0)
  end
end
