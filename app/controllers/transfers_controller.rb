class TransfersController < ApplicationController
  def index
    load_index
  end

  def create
    @transfer = Transfer.new(transfer_params)
    company = BankFileConfig.find_company_by_name(@transfer.company_name)

    if company.nil?
      @transfer.errors.add(:company_name, "no está configurada")
      load_index
      @show_transfer_modal = true
      render :index, status: :unprocessable_content
    else
      @transfer.company_name = company.name

      Transfer.transaction do
        @transfer.save!
        @transfer.recipient.update!(last_used_at: Time.current)
      end

      redirect_to transfers_path, notice: "Transferencia agregada."
    end
  rescue ActiveRecord::RecordInvalid
    load_index
    @show_transfer_modal = true
    render :index, status: :unprocessable_content
  end

  def destroy
    transfer = Transfer.find(params[:id])
    transfer.destroy!
    redirect_to transfers_path, notice: "Transferencia eliminada."
  end

  private

  def load_index
    @transfers = Transfer.includes(:recipient).order(created_at: :desc).limit(100)
    @companies = BankFileConfig.companies
    @transfer ||= Transfer.new
  end

  def transfer_params
    params.require(:transfer).permit(
      :recipient_id, :company_name, :document_type, :document_number, :amount
    )
  end
end
