Rails.application.routes.draw do
  devise_for :accounts
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/*
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest

  resources :posts, only: [:index] do
    member do
      get :open
    end
  end

  resources :writing_entries, only: [:index, :new, :create, :show, :edit, :update] do
    member do
      patch :toggle_status
    end
    resources :versions, only: [:show, :create], param: :number, controller: "entry_versions"
    resources :comment_threads, only: [:create, :update] do
      resources :comments, only: :create
    end
  end
  get 'profile', to: 'profiles#show'
  patch 'profile', to: 'profiles#update'
  patch 'profile/avatar', to: 'profiles#update_avatar'

  get 'writing_prompt', to: 'writing#prompt'
  get 'todo', to: 'pages#todo'
  get "posts/:post_type", to: "posts#by_type", as: :posts_by_type,
      constraints: { post_type: /long_form|links_roundup/ }

  # Defines the root path route ("/")
  root "pages#landing"
end
