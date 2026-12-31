Rails.application.routes.draw do
  devise_for :users
  authenticated(:user) { root 'today#show', as: :today }
  root 'landing#show'
  resource :setup, only: %i[show create], controller: 'setup'
  get 'up', to: 'rails/health#show' # answers once the app is running
  post 'waitlist', to: 'landing#join'
  get 'waitlist', to: redirect('/') # where a mistake in the form leaves you, if you reload or come back

  get 'invites/:token', to: 'invites#show', as: :invite
  post 'invites/:token', to: 'invites#create'
  resource :profile, only: :update
  resource :settings, only: :show
  resource :phone, only: %i[create update destroy] do
    post :confirm
  end
  resource :text_service, only: %i[update destroy]

  resource :search, only: :show, controller: 'search'
  resource :calendar, only: :show, controller: 'calendar'

  resources :boards, only: %i[index show create update destroy] do
    get :archive, on: :member
    get :export, on: :member
    resources :lists, only: :create
    resources :labels, only: :create
    resource :invite, only: %i[create destroy], controller: 'board_invites'
    resources :people, only: :destroy
    resource :trello_download, only: %i[show create]
  end

  resources :trello_imports, only: :create

  resources :lists, only: %i[update destroy] do
    member do
      post :arrange
      post :archive_cards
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
    resources :blocks, only: %i[create destroy], controller: 'card_blocks'
  end

  resources :labels, :checklist_items, only: %i[update destroy]
  resources :comments, only: :destroy
  resources :files, only: %i[show destroy]
end
