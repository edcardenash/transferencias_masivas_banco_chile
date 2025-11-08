class RecipientsController < ApplicationController
  def index
    @recipients = Recipient.recent.limit(100)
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
    @recipient.destroy
    redirect_to recipients_path, notice: "Destinatario eliminado."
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
# app/controllers/recipients_controller.rb
class RecipientsController < ApplicationController
  def index
    @recipients = Recipient.recent.limit(100)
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
    @recipient.destroy
    redirect_to recipients_path, notice: "Destinatario eliminado."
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
