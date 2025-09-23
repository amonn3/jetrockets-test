Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      resources :posts, only: [:create] do
        collection do
          get :top
        end
      end
      resources :ratings, only: [:create]
      get "ips/multi_author", to: "ips#index"
    end
  end
end
