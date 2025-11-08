class Recipient < ApplicationRecord
  validates :payee_name, presence: true, length: { maximum: 100 }
  validates :payee_rut,  presence: true, length: { maximum: 12 }
  validates :bank_name,  presence: true
  validates :account_number, presence: true
  validates :email, allow_blank: true,
                    format: { with: URI::MailTo::EMAIL_REGEXP }

  scope :recent, -> { order(last_used_at: :desc) }
end
