Rails.application.routes.draw do
  # Health check
  get "up" => "rails/health#show", as: :rails_health_check

  # Auth
  get    "login",   to: "sessions#new",     as: :login
  post   "session", to: "sessions#create",  as: :session
  delete "session", to: "sessions#destroy"
  get    "signup",  to: "registrations#new", as: :signup
  post   "signup",  to: "registrations#create"
  get    "forgot-password", to: "password_resets#new", as: :forgot_password
  post   "forgot-password", to: "password_resets#create"
  get    "reset-password/:token", to: "password_resets#edit", as: :edit_password_reset
  patch  "reset-password/:token", to: "password_resets#update", as: :reset_password
  # Legacy-user password setup (they signed in with email only and now need a password)
  get    "set-password",   to: "passwords#new",    as: :set_password
  patch  "set-password",   to: "passwords#update"

  # Admin: user management
  resources :users, only: [ :index, :new, :create, :edit, :update, :destroy ]
  post "users/:id/reset-link", to: "users#reset_link", as: :reset_link_user

  # Admin: TennisLink fetch POC (Session 15)
  get "admin/members", to: "admin#members", as: :admin_members
  # Beta feedback (Tara, Nov 24 2026).
  post  "feedback", to: "feedbacks#create", as: :feedback
  # Private thumbs up or down on features (Tara, Dec 24 2026).
  post  "feature-votes", to: "feature_votes#create", as: :feature_votes
  get   "admin/feedback", to: "feedbacks#index", as: :admin_feedback
  get   "admin/score-reads", to: "admin#score_reads", as: :admin_score_reads
  delete "admin/feedback/:id", to: "feedbacks#destroy", as: :admin_feedback_item
  patch "beta/welcomed", to: "feedbacks#welcomed", as: :beta_welcomed
  get "admin/duplicates", to: "admin#duplicates", as: :admin_duplicates
  post "admin/merge", to: "admin#merge", as: :admin_merge
  get "admin/rating-test", to: "admin#rating_test", as: :admin_rating_test
  get "admin/tennislink_test", to: "admin#tennislink_test", as: :admin_tennislink_test
  get "admin/usta_import", to: "admin#usta_import", as: :admin_usta_import
  post "admin/usta_import", to: "admin#usta_import"

  # Friendlies: book a casual match and share one link to fill the courts
  # Bux-Mont / Del-Tri club addresses (edited from those teams' Standings tab)
  resources :clubs, only: [ :new, :create, :edit, :update, :destroy ]

  get    "friendlies", to: "friendlies#index", as: :friendlies
  get    "friendlies/new", to: "friendlies#new", as: :new_friendly
  post   "friendlies", to: "friendlies#create"
  # "Can you play?" link for one match: players answer Yes / No, no account needed.
  get  "a/:token", to: "match_polls#show", as: :match_poll
  post "a/:token", to: "match_polls#answer", as: :match_poll_answer
  # The same match, asked of the team's Subs list ("Can you sub?").
  get  "a/:token/subs", to: "match_polls#show", as: :match_sub_poll, defaults: { subs: "1" }
  get    "f/:token", to: "friendlies#show", as: :friendly
  patch  "f/:token", to: "friendlies#update"
  delete "f/:token", to: "friendlies#destroy"
  patch  "f/:token/archive", to: "friendlies#archive", as: :archive_friendly
  patch  "friendlies/archive_all", to: "friendlies#archive_all", as: :archive_all_friendlies
  get    "f/:token/edit", to: "friendlies#edit", as: :edit_friendly
  post   "f/:token/claim", to: "friendlies#claim", as: :claim_friendly
  delete "f/:token/claim", to: "friendlies#unclaim"
  post   "f/:token/players", to: "friendlies#add_player", as: :friendly_players
  patch  "f/:token/spots/:spot_id/toggle", to: "friendlies#toggle_spot", as: :toggle_friendly_spot
  patch  "f/:token/spots/:spot_id/level", to: "friendlies#set_level", as: :friendly_spot_level
  patch  "f/:token/court_levels", to: "friendlies#set_court_levels", as: :friendly_court_levels
  post   "f/:token/lineup", to: "friendlies#generate", as: :friendly_lineup
  patch  "f/:token/lineup/swap", to: "friendlies#swap", as: :swap_friendly_lineup
  patch  "f/:token/lineup/sets/:set/done", to: "friendlies#set_done", as: :friendly_set_done
  patch  "f/:token/lineup/sets/:set/courts/:court/score", to: "friendlies#score", as: :friendly_court_score
  # Scores anyone with the link can enter, no sign-in (Tara, Nov 23 2026).
  post   "f/:token/scores", to: "friendlies#save_score", as: :friendly_scores
  delete "f/:token/scores/:court", to: "friendlies#remove_score", as: :friendly_score
  patch  "f/:token/scores/lock", to: "friendlies#lock_scores", as: :lock_friendly_scores

  # Add a whole USTA team from its TennisLink Team Summary file
  get  "usta-teams/new", to: "usta_teams#new", as: :new_usta_team
  post "usta-teams/preview", to: "usta_teams#preview", as: :preview_usta_teams
  post "usta-teams", to: "usta_teams#create", as: :usta_teams

  # Ratings: USTA match history from players' TennisLink "Individual Result" files
  get  "ratings", to: "ratings#index", as: :ratings
  get  "ratings/player", to: "ratings#show", as: :ratings_player
  get  "ratings/upload", to: "ratings#new", as: :ratings_upload
  post "ratings/upload", to: "ratings#create"

  # Pull results from the public Google Sheet
  post "admin/sync_scores", to: "admin#sync_scores", as: :admin_sync_scores

  # Join link
  get "join/:code", to: "joins#show", as: :join_team

  # Find / create teams
  get "find-team", to: "teams#search", as: :find_team
  # "Ask to join" a team found in Find a Team; a captain approves (Tara, Nov 30 2026).
  post  "teams/:id/ask-to-join", to: "join_requests#create", as: :ask_to_join_team
  patch "join-requests/:id/approve", to: "join_requests#approve", as: :approve_join_request
  patch "join-requests/:id/decline", to: "join_requests#decline", as: :decline_join_request
  get  "create-team", to: "teams#new", as: :new_team
  post "create-team", to: "teams#create", as: :create_team

  # Core app
  resources :teams, only: [ :index, :show, :destroy ] do
    resources :events, only: [ :create, :destroy ], controller: "team_events" do
      # Captains: turn a calendar entry into a real match (so it can get a score).
      post :make_match, on: :member
    end
    resources :subs, only: [ :create, :destroy ], controller: "team_subs"
    resources :matches, only: [ :index, :new, :create, :show, :edit, :update ] do
      member do
        get  "results", to: "matches#edit_results", as: :edit_results
        patch "results", to: "matches#update_results", as: :results
        # A player enters just her own line (captains still use results).
        get   "my_line", to: "matches#edit_my_line", as: :my_line
        patch "my_line", to: "matches#update_my_line"
        post  "read_score", to: "matches#read_score", as: :read_score
        # Captain: one picture fills every line on Enter scores (Tara, Dec 11 2026).
        post  "read_scores", to: "matches#read_scores", as: :read_scores
        # Before a match: the other team's players, records and usual partners.
        get   "preview", to: "matches#preview", as: :preview
      end
      resource :lineup, only: [ :edit, :update ] do
        get "confirm", on: :member
        patch "confirm", on: :member
      end
    end
    resources :division_teams, only: [ :show ] do
      member do
        get :scorecard
        get :roster
      end
    end
    get "captain", to: "matches#captain", as: :captain
    member do
      post "add_player", to: "teams#add_player"
      post "make_captain", to: "teams#make_captain"
      post "paste_roster", to: "teams#paste_roster"
      post "archive_season", to: "teams#archive_season"
      post "sync_scores", to: "teams#sync_scores"
      post "advance", to: "teams#advance"
      post "archive", to: "teams#archive"
      get  "usta_upload", to: "usta_uploads#new", as: :usta_upload
      post "usta_upload", to: "usta_uploads#preview"
      post "usta_upload/confirm", to: "usta_uploads#create", as: :usta_upload_confirm
      post "unarchive", to: "teams#unarchive"
      get  "edit_standings", to: "teams#edit_standings"
      patch "update_standings", to: "teams#update_standings"
      get "edit_info", to: "teams#edit_info"
      patch "update_info", to: "teams#update_info"
    end
  end

  # Availability AJAX endpoint (Phase 2 feature — routes preserved but unused on index page)
  post "matches/:match_id/availability", to: "availabilities#update", as: :match_availability

  get "profile",      to: "profiles#show", as: :profile
  post "profile/deltri", to: "profiles#connect_deltri", as: :connect_deltri
  post "profile/city",   to: "profiles#update_city",    as: :profile_city
  post "profile/calendar", to: "profiles#connect_calendar", as: :connect_calendar
  post "profile/deltri/refresh", to: "profiles#refresh_deltri", as: :refresh_deltri
  # Any player: upload your own TennisLink Individual Player Record (how-to + form).
  get  "profile/usta-results", to: "profiles#usta_results", as: :profile_usta_results
  post "profile/usta-results", to: "profiles#upload_usta_results"
  # Settings: private links (Google Calendar iCal, league player page). Kept
  # off the profile page, which teammates can see.
  get "settings", to: "profiles#settings", as: :settings
  get "players/:id",  to: "profiles#player", as: :player

  # Privacy Policy and Terms of Use: public, no sign-in needed.
  get "about",   to: "pages#about",   as: :about
  get "privacy", to: "pages#privacy", as: :privacy
  get "terms",   to: "pages#terms",   as: :terms

  # Stats test page (pulls from Google Sheets)
  get "stats-test", to: "pages#stats_test", as: :stats_test

  # Lineups dashboard — all upcoming matches across user's teams
  get "lineups", to: "lineups#dashboard", as: :lineups_dashboard

  # Players & Teams lookup — search/browse everyone in YOUR leagues
  get "lookup", to: "lookups#index", as: :lookup
  get "search", to: "searches#index", as: :search

  # Root: sends logged-in users to My Teams; logged-out users to login
  root "pages#home"
end
