FactoryBot.define do
  factory :recipient do
    company_name { "Empresa Ejemplo" }
    payee_name { "Beneficiario Ejemplo" }
    payee_rut { "12345678-5" }
    bank_name { "Banco Ejemplo" }
    bank_rut { "97.004.000-5" }
    account_type { "corriente" }
    account_number { "123456789" }
    email { "beneficiario@example.com" }
    last_used_at { Time.current }
  end
end
