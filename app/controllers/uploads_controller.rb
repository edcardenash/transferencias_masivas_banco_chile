class UploadsController < ApplicationController
  def new
  end

  def create
    if params[:file].blank?
      redirect_to root_path, alert: "Debes seleccionar un archivo Excel." and return
    end

    begin
      content = ExcelToBankFile.generate(params[:file].path)
      send_data content,
                filename: "transferencias_#{Time.zone.today.strftime('%Y%m%d')}.txt",
                type: "text/plain",
                disposition: "attachment"
    rescue => e
      Rails.logger.error("Error generando archivo: #{e.message}")
      redirect_to root_path, alert: "Error procesando el archivo: #{e.message}"
    end
  end
end
