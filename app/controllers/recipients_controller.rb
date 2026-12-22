class RecipientsController < ApplicationController
  def index
    @recipients = Recipient.recent.limit(100)
  end

  def search
    query = params[:q].to_s.strip
    return render json: [] if query.length < 2

    pattern = "#{ActiveRecord::Base.sanitize_sql_like(query.downcase)}%"
    rut_pattern = query.gsub(/[^0-9k]/i, "").downcase
    conditions = ["lower(payee_name) LIKE :name_pattern"]
    search_params = { name_pattern: pattern }

    if rut_pattern.length >= 2
      conditions << "regexp_replace(lower(payee_rut), '[^0-9k]', '', 'g') LIKE :rut_pattern"
      search_params[:rut_pattern] = "#{ActiveRecord::Base.sanitize_sql_like(rut_pattern)}%"
    end

    recipients = Recipient
      .where(conditions.join(" OR "), search_params)
      .select(:id, :payee_name, :payee_rut, :bank_name, :account_type, :account_number)
      .order(Arel.sql("last_used_at DESC NULLS LAST, id DESC"))
      .limit(10)

    suggestions = recipients.map do |recipient|
      {
        id: recipient.id,
        label: "#{recipient.payee_name} — #{recipient.payee_rut} — #{recipient.bank_name} — #{recipient.account_type} #{recipient.account_number}"
      }
    end

    render json: suggestions
  end

  def show
    @recipient = Recipient.find(params[:id])
  end

  def edit
    @recipient = Recipient.find(params[:id])
  end

  def update
    @recipient = Recipient.find(params[:id])
    if @recipient.update(recipient_params)
      redirect_to @recipient, notice: "Destinatario actualizado."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @recipient = Recipient.find(params[:id])
    if @recipient.destroy
      redirect_to recipients_path, notice: "Destinatario eliminado."
    else
      redirect_to @recipient, alert: @recipient.errors.full_messages.to_sentence
    end
  end

  private

  def recipient_params
    params.require(:recipient).permit(
      :company_name, :payee_name, :payee_rut,
      :bank_name, :bank_rut, :account_type,
      :account_number, :email
    )
  end
end
