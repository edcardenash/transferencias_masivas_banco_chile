class TransferFilesController < ApplicationController
  def create
    selected_ids = Array(params[:transfer_ids]).reject(&:blank?).uniq
    unless selected_ids.any? && selected_ids.all? { |id| id.match?(/\A\d+\z/) }
      redirect_to transfers_path, alert: "Selecciona al menos una transferencia válida." and return
    end

    transfers = Transfer.includes(:recipient).where(id: selected_ids).order(:id)
    unless transfers.size == selected_ids.size
      redirect_to transfers_path, alert: "Una o más transferencias seleccionadas ya no existen." and return
    end

    download = SelectedTransfersToBankFiles.generate(transfers)
    send_data download.content,
              filename: download.filename,
              type: download.content_type,
              disposition: "attachment"
  rescue SelectedTransfersToBankFiles::GenerationError => error
    redirect_to transfers_path, alert: error.message
  end
end
