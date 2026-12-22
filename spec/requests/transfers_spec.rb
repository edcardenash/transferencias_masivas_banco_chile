require "rails_helper"

RSpec.describe "Transfers", type: :request do
  let(:recipient) { FactoryBot.create(:recipient) }
  let(:company) do
    BankFileConfig::Company.new(name: "Empresa Uno", rut: "12345678-5", charge_account: "1234567890")
  end

  before do
    allow(BankFileConfig).to receive(:companies).and_return([company])
  end

  it "lists saved transfers and provides a recipient search field" do
    transfer = create_transfer(recipient: recipient)

    get transfers_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(transfer.document_number, "Buscar destinatario", company.name)
  end

  it "creates a transfer and updates the recipient last-used timestamp" do
    expect do
      post transfers_path, params: {
        transfer: {
          recipient_id: recipient.id,
          company_name: company.name,
          document_type: "FACTURA",
          document_number: "F-100",
          amount: "25000"
        }
      }
    end.to change(Transfer, :count).by(1)

    expect(response).to redirect_to(transfers_path)
    expect(recipient.reload.last_used_at).to be_present
  end

  it "does not create transfers for an unconfigured company" do
    expect do
      post transfers_path, params: {
        transfer: {
          recipient_id: recipient.id,
          company_name: "Empresa desconocida",
          document_type: "FACTURA",
          document_number: "F-100",
          amount: "25000"
        }
      }
    end.not_to change(Transfer, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("no está configurada")
  end

  it "rejects amounts that exceed the bank file field width" do
    expect do
      post transfers_path, params: {
        transfer: {
          recipient_id: recipient.id,
          company_name: company.name,
          document_type: "FACTURA",
          document_number: "F-100",
          amount: "100000000000"
        }
      }
    end.not_to change(Transfer, :count)

    expect(response).to have_http_status(:unprocessable_content)
  end

  it "generates one named text file for one selected transfer" do
    transfer = create_transfer(recipient: recipient)
    configure_bank

    post transfer_files_path, params: { transfer_ids: [transfer.id] }

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/plain")
    expect(response.headers["Content-Disposition"]).to include("transferencias_empresa_uno_123456785")
    expect(response.body.chomp.length).to eq(219)
  end

  it "requires at least one selected transfer" do
    post transfer_files_path, params: { transfer_ids: [""] }

    expect(response).to redirect_to(transfers_path)
    expect(flash[:alert]).to include("Selecciona al menos una")
  end

  it "packages separate company files in a zip when selected transfers have different payers" do
    second_company = BankFileConfig::Company.new(
      name: "Empresa Dos",
      rut: "98765432-1",
      charge_account: "9876543210"
    )
    allow(BankFileConfig).to receive(:find_company_by_name) do |name|
      [company, second_company].find { |configured| configured.name == name }
    end
    configure_bank
    first = create_transfer(recipient: recipient, company_name: company.name)
    second = create_transfer(
      recipient: recipient,
      company_name: second_company.name,
      document_number: "F-200"
    )

    post transfer_files_path, params: { transfer_ids: [first.id, second.id] }

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("application/zip")
    zip = Zip::File.open_buffer(StringIO.new(response.body))
    expect(zip.entries.map(&:name)).to contain_exactly(
      a_string_including("empresa_uno"),
      a_string_including("empresa_dos")
    )
  ensure
    zip&.close
  end

  it "splits a company's selected transfers at the bank-file limit" do
    configure_bank
    transfers = (BankFileGenerator::MAX_PER_FILE + 1).times.map do |index|
      create_transfer(recipient: recipient, document_number: "F-#{index}")
    end

    post transfer_files_path, params: { transfer_ids: transfers.map(&:id) }

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("application/zip")
    zip = Zip::File.open_buffer(StringIO.new(response.body))
    expect(zip.entries.map(&:name)).to contain_exactly(
      a_string_including("parte_1"),
      a_string_including("parte_2")
    )
  ensure
    zip&.close
  end

  def create_transfer(recipient:, company_name: company.name, document_number: "F-100")
    Transfer.create!(
      recipient: recipient,
      company_name: company_name,
      document_type: "FACTURA",
      document_number: document_number,
      amount: 25_000
    )
  end

  def configure_bank
    bank = BankFileConfig::Bank.new(name: "Banco Ejemplo", rut: "11.111.111-1")
    allow(BankFileConfig).to receive(:find_bank_by_name).with(recipient.bank_name).and_return(bank)
  end
end
