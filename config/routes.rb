Rails.application.routes.draw do
  # require 'sidekiq/web'
  # mount Sidekiq::Web => '/sidekiq'

  # Project resource (uses slug for lookup)
  resources :projects,
            only: [:new, :create, :show, :destroy],
            param: :slug do
    member do
      get    :download
      get    :files
      get    'file/*path',    action: :file,    as: :file,    constraints: { path: /.*/ }
      patch  'file/*path',    action: :update_file
      get    :preview
      post   :github_push
      get    :status
    end
  end

  # "Chat" endpoint for prompt → project#create
  get  '/chat', to: 'projects#new',    as: :chat
  post '/chat', to: 'projects#create'

  # Make it the home page
  root to: 'projects#new'
end
