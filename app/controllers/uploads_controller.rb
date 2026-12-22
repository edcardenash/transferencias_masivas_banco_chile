class UploadsController < ApplicationController
  MAX_UPLOAD_SIZE = 5.megabytes
  ALLOWED_EXTENSIONS = %w[.xls .xlsx].freeze

  def new
  end

  def create
    file = params[:file]
    if file.blank?
      redirect_to root_path, alert: "Debes seleccionar un archivo Excel." and return
    end

    extension = File.extname(file.original_filename).downcase
    unless ALLOWED_EXTENSIONS.include?(extension)
      redirect_to root_path, alert: "El archivo debe tener extensión .xlsx o .xls." and return
    end

    if file.size > MAX_UPLOAD_SIZE
      redirect_to root_path, alert: "El archivo no puede superar los 5 MB." and return
    end

    content = ExcelToBankFile.generate(file.path)
    send_data content,
              filename: "transferencias_#{Time.zone.today.strftime('%Y%m%d')}.txt",
              type: "text/plain",
              disposition: "attachment"
  rescue ExcelToBankFile::ProcessingError => error
    redirect_to root_path, alert: error.message
  end
end
