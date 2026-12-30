Rails.application.routes.draw do
  devise_for :users
  root 'today#show'

  resource :search, only: :show, controller: 'search'

  resources :boards, only: %i[index show create update destroy] do
    get :archive, on: :member
    resources :lists, only: :create
    resources :labels, only: :create
  end

  resources :lists, only: %i[update destroy] do
    member do
      post :archive
      post :restore
    end
    resources :cards, only: :create
  end

  resources :cards, only: %i[show update destroy] do
    member do
      post :move
      post :archive
      post :restore
    end
    resources :checklist_items, only: :create
    resources :comments, only: :create
    resources :files, only: :create
  end

  resources :labels, :checklist_items, only: %i[update destroy]
  resources :comments, only: :destroy
  resources :files, only: %i[show destroy]
end
