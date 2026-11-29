Rails.application.routes.draw do
  root "trips#new"

  resources :trips, only: [ :create ]

  scope "t/:trip_token", as: :trip do
    get "/", to: "trips#show", as: ""
    get "notes", to: "trips#edit", as: :notes
    get "who", to: "names#new", as: :who
    get "settings", to: "trips#settings", as: :settings
    patch "settings", to: "trips#update_settings"
    patch "notes", to: "trips#update"
    resources :meals, only: [ :new, :create, :edit, :update, :destroy ] do
      post :cleanup, on: :member
      post :merge, on: :member
      post :restore, on: :collection
    end
    resources :shopping_items, only: [ :update ]
    resources :staples, only: [ :create, :update, :destroy ]
    get "shopping-list", to: "trips#shopping_list", as: :shopping_list
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
