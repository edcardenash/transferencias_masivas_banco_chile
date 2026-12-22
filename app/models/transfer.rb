class Transfer < ApplicationRecord
  belongs_to :recipient

  validates :company_name, presence: true
  validates :document_type, presence: true, length: { maximum: 100 }
  validates :document_number, presence: true, length: { maximum: 100 }
  validates :amount, numericality: {
    only_integer: true,
    greater_than: 0,
    less_than_or_equal_to: 99_999_999_999
  }
end
