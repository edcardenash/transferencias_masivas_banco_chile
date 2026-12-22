require 'rails_helper'

RSpec.describe Recipient, type: :model do
  it "accepts a recipient with a basic Chilean RUT format" do
    expect(FactoryBot.build(:recipient)).to be_valid
  end

  it "rejects a RUT without a basic Chilean format" do
    recipient = FactoryBot.build(:recipient, payee_rut: "123")

    expect(recipient).not_to be_valid
    expect(recipient.errors[:payee_rut]).to be_present
  end

  it "rejects an invalid email address" do
    recipient = FactoryBot.build(:recipient, email: "not-an-email")

    expect(recipient).not_to be_valid
    expect(recipient.errors[:email]).to be_present
  end
end
