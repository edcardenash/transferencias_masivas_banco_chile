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
end
