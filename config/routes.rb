Rails.application.routes.draw do
  root "uploads#new"

  resource :uploads, only: [:new, :create]
  resources :recipients, only: [:index, :show, :edit, :update, :destroy]
end
