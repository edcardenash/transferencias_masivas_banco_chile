Rails.application.routes.draw do
  root "uploads#new"

  resource :uploads, only: [:new, :create]
  resources :recipients, only: [:index, :show, :edit, :update, :destroy] do
    collection do
      get :search
    end
  end
  resources :transfers, only: [:index, :create, :destroy]
  post "transfer-files", to: "transfer_files#create", as: :transfer_files
end
