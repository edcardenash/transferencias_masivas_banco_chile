class Recipient < ApplicationRecord
  has_many :transfers, dependent: :restrict_with_error

  validates :payee_name, presence: true, length: { maximum: 100 }
  validates :payee_rut,  presence: true, length: { maximum: 12 }
  validates :bank_name,  presence: true
  validates :account_number, presence: true
  validates :email, allow_blank: true,
                    format: { with: URI::MailTo::EMAIL_REGEXP }

  validate :payee_rut_has_basic_format

  scope :recent, -> { order(Arel.sql("last_used_at DESC NULLS LAST")) }

  private

  def payee_rut_has_basic_format
    normalized_rut = payee_rut.to_s.gsub(/[^0-9Kk]/, "").upcase
    return if normalized_rut.match?(/\A\d{7,8}[0-9K]\z/)

    errors.add(:payee_rut, "debe tener entre 7 y 8 dígitos y un dígito verificador")
  end
end
