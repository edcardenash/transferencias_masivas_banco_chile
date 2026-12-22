require 'rails_helper'

RSpec.describe "Recipients", type: :request do
  let(:recipient) { FactoryBot.create(:recipient) }

  it "renders the recipient details" do
    get recipient_path(recipient)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(recipient.payee_name)
  end

  it "renders the recipient edit form" do
    get edit_recipient_path(recipient)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Editar destinatario")
  end

  it "lists recipients with a last-used timestamp before unused recipients" do
    recent = FactoryBot.create(:recipient, payee_rut: "12345678-5", last_used_at: Time.current)
    unused = FactoryBot.create(:recipient, payee_rut: "87654321-0", last_used_at: nil)

    get recipients_path

    expect(response).to have_http_status(:ok)
    expect(response.body.index(recent.payee_rut)).to be < response.body.index(unused.payee_rut)
  end

  it "suggests recipients by name and normalized RUT with a bounded result set" do
    12.times do |index|
      FactoryBot.create(
        :recipient,
        payee_name: "Beneficiario #{index}",
        payee_rut: "12345678-#{index % 10}"
      )
    end
    FactoryBot.create(:recipient, payee_name: "Otro", payee_rut: "12.345.678-5")

    get search_recipients_path, params: { q: "12345678" }

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("application/json")
    suggestions = JSON.parse(response.body)
    expect(suggestions.length).to eq(10)
    expect(suggestions).to include(
      a_hash_including("label" => a_string_including("12.345.678-5"))
    )
  end

  it "suggests recipients by name prefix" do
    recipient = FactoryBot.create(:recipient, payee_name: "Beneficiario Encontrado")

    get search_recipients_path, params: { q: "beneficiario enc" }

    expect(response).to have_http_status(:ok)
    expect(JSON.parse(response.body)).to include(
      a_hash_including("id" => recipient.id, "label" => a_string_including(recipient.payee_name))
    )
  end

  it "does not search until at least two characters are provided" do
    FactoryBot.create(:recipient)

    get search_recipients_path, params: { q: "B" }

    expect(response).to have_http_status(:ok)
    expect(JSON.parse(response.body)).to eq([])
  end
end
