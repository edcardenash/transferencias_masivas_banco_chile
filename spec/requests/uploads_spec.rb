require 'rails_helper'
require 'tempfile'

RSpec.describe "Uploads", type: :request do
  it "rejects unsupported file extensions" do
    upload, tempfile = uploaded_file("payments.csv", "content")

    post uploads_path, params: { file: upload }

    expect(response).to redirect_to(root_path)
    expect(flash[:alert]).to include(".xlsx o .xls")
  ensure
    tempfile&.close!
  end

  it "rejects files larger than 5 MB" do
    upload, tempfile = uploaded_file("payments.xlsx", "x" * (UploadsController::MAX_UPLOAD_SIZE + 1))

    post uploads_path, params: { file: upload }

    expect(response).to redirect_to(root_path)
    expect(flash[:alert]).to include("5 MB")
  ensure
    tempfile&.close!
  end

  def uploaded_file(filename, content)
    tempfile = Tempfile.new(["upload", File.extname(filename)])
    tempfile.binmode
    tempfile.write(content)
    tempfile.rewind

    upload = Rack::Test::UploadedFile.new(
      tempfile.path,
      "application/octet-stream",
      true,
      original_filename: filename
    )
    [upload, tempfile]
  end
end
