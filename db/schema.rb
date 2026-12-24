# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_24_180000) do
  create_table "availabilities", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "match_id", null: false
    t.string "message"
    t.string "status", default: "no_response", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["match_id"], name: "index_availabilities_on_match_id"
    t.index ["user_id", "match_id"], name: "index_availabilities_on_user_id_and_match_id", unique: true
    t.index ["user_id"], name: "index_availabilities_on_user_id"
  end

  create_table "clubs", force: :cascade do |t|
    t.string "address"
    t.string "aliases"
    t.datetime "created_at", null: false
    t.string "league", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["league", "name"], name: "index_clubs_on_league_and_name", unique: true
  end

  create_table "division_teams", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "games_lost", default: 0, null: false
    t.integer "games_won", default: 0, null: false
    t.decimal "games_won_pct", precision: 5, scale: 2
    t.integer "losses", default: 0, null: false
    t.integer "matches_played", default: 0, null: false
    t.string "name", null: false
    t.integer "points", default: 0, null: false
    t.integer "position"
    t.integer "sets_lost", default: 0, null: false
    t.integer "sets_won", default: 0, null: false
    t.string "source_url"
    t.integer "tennis_team_id", null: false
    t.integer "ties", default: 0, null: false
    t.datetime "updated_at", null: false
    t.integer "wins", default: 0, null: false
    t.index ["tennis_team_id", "name"], name: "index_division_teams_on_tennis_team_id_and_name", unique: true
    t.index ["tennis_team_id"], name: "index_division_teams_on_tennis_team_id"
  end

  create_table "external_events", force: :cascade do |t|
    t.boolean "all_day", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "ends_at"
    t.string "location"
    t.datetime "starts_at"
    t.boolean "tennis", default: false, null: false
    t.string "title"
    t.string "uid"
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["user_id", "starts_at"], name: "index_external_events_on_user_id_and_starts_at"
    t.index ["user_id"], name: "index_external_events_on_user_id"
  end

  create_table "feature_votes", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "feature", null: false
    t.boolean "liked", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["user_id", "feature"], name: "index_feature_votes_on_user_id_and_feature", unique: true
    t.index ["user_id"], name: "index_feature_votes_on_user_id"
  end

  create_table "feedbacks", force: :cascade do |t|
    t.boolean "anonymous", default: false, null: false
    t.datetime "created_at", null: false
    t.text "message", null: false
    t.string "name"
    t.string "page"
    t.datetime "updated_at", null: false
    t.integer "user_id"
    t.index ["user_id"], name: "index_feedbacks_on_user_id"
  end

  create_table "friendlies", force: :cascade do |t|
    t.datetime "archived_at"
    t.text "court_levels"
    t.integer "courts", default: 1, null: false
    t.datetime "created_at", null: false
    t.datetime "ends_at"
    t.string "format", default: "doubles", null: false
    t.string "kind", default: "friendly", null: false
    t.string "level_mode", default: "any", null: false
    t.text "lineup"
    t.string "location"
    t.integer "max_courts"
    t.text "notes"
    t.integer "organizer_id", null: false
    t.datetime "scores_locked_at"
    t.integer "sets_count", default: 3, null: false
    t.datetime "starts_at", null: false
    t.string "title", default: "Friendly", null: false
    t.string "token", null: false
    t.datetime "updated_at", null: false
    t.index ["archived_at"], name: "index_friendlies_on_archived_at"
    t.index ["organizer_id"], name: "index_friendlies_on_organizer_id"
    t.index ["starts_at"], name: "index_friendlies_on_starts_at"
    t.index ["token"], name: "index_friendlies_on_token", unique: true
  end

  create_table "friendly_scores", force: :cascade do |t|
    t.integer "court", null: false
    t.datetime "created_at", null: false
    t.string "entered_by", null: false
    t.integer "friendly_id", null: false
    t.text "history"
    t.string "pair_a"
    t.string "pair_b"
    t.text "sets"
    t.datetime "updated_at", null: false
    t.index ["friendly_id", "court"], name: "index_friendly_scores_on_friendly_id_and_court", unique: true
    t.index ["friendly_id"], name: "index_friendly_scores_on_friendly_id"
  end

  create_table "friendly_spots", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "friendly_id", null: false
    t.string "guest_key"
    t.boolean "in_lineup", default: true, null: false
    t.decimal "level", precision: 2, scale: 1
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id"
    t.index ["friendly_id"], name: "index_friendly_spots_on_friendly_id"
    t.index ["user_id"], name: "index_friendly_spots_on_user_id"
  end

  create_table "join_requests", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "decided_at"
    t.integer "decided_by_id"
    t.string "status", default: "pending", null: false
    t.integer "tennis_team_id", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["tennis_team_id"], name: "index_join_requests_on_tennis_team_id"
    t.index ["user_id", "tennis_team_id"], name: "index_join_requests_on_user_id_and_tennis_team_id", unique: true
    t.index ["user_id"], name: "index_join_requests_on_user_id"
  end

  create_table "lineup_slots", force: :cascade do |t|
    t.string "confirmation", default: "pending", null: false
    t.datetime "confirmed_at"
    t.datetime "created_at", null: false
    t.string "line_type", null: false
    t.integer "lineup_id", null: false
    t.integer "position", null: false
    t.string "start_time"
    t.datetime "updated_at", null: false
    t.integer "user_id"
    t.index ["lineup_id", "user_id"], name: "index_lineup_slots_on_lineup_id_and_user_id", unique: true
    t.index ["lineup_id"], name: "index_lineup_slots_on_lineup_id"
    t.index ["user_id"], name: "index_lineup_slots_on_user_id"
  end

  create_table "lineups", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "match_id", null: false
    t.boolean "published", default: false, null: false
    t.datetime "published_at"
    t.datetime "updated_at", null: false
    t.index ["match_id"], name: "index_lineups_on_match_id", unique: true
  end

  create_table "match_line_players", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "match_line_id", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["match_line_id", "user_id"], name: "index_match_line_players_on_match_line_id_and_user_id", unique: true
    t.index ["match_line_id"], name: "index_match_line_players_on_match_line_id"
    t.index ["user_id"], name: "index_match_line_players_on_user_id"
  end

  create_table "match_lines", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "entered_at"
    t.integer "entered_by_id"
    t.string "line_type", null: false
    t.integer "match_id", null: false
    t.string "opponents"
    t.integer "position", null: false
    t.string "result"
    t.string "set1_score"
    t.string "set2_score"
    t.string "set3_score"
    t.datetime "updated_at", null: false
    t.index ["match_id", "position"], name: "index_match_lines_on_match_id_and_position", unique: true
    t.index ["match_id"], name: "index_match_lines_on_match_id"
  end

  create_table "matches", force: :cascade do |t|
    t.string "availability_token"
    t.datetime "created_at", null: false
    t.string "home_away"
    t.string "location"
    t.datetime "match_date", null: false
    t.string "match_time"
    t.text "notes"
    t.string "opponent"
    t.string "playoff_level"
    t.string "result"
    t.string "score_summary"
    t.string "scorecard_url"
    t.integer "tennis_team_id", null: false
    t.datetime "updated_at", null: false
    t.string "usta_status"
    t.index ["availability_token"], name: "index_matches_on_availability_token", unique: true
    t.index ["tennis_team_id", "match_date"], name: "index_matches_on_tennis_team_id_and_match_date"
    t.index ["tennis_team_id"], name: "index_matches_on_tennis_team_id"
  end

  create_table "merged_users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "from_user_id", null: false
    t.integer "into_user_id", null: false
    t.datetime "updated_at", null: false
    t.index ["from_user_id"], name: "index_merged_users_on_from_user_id", unique: true
  end

  create_table "notifications", force: :cascade do |t|
    t.integer "actor_id", null: false
    t.string "body", null: false
    t.datetime "created_at", null: false
    t.string "kind", null: false
    t.integer "match_id", null: false
    t.boolean "read", default: false, null: false
    t.integer "tennis_team_id", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["actor_id"], name: "index_notifications_on_actor_id"
    t.index ["match_id"], name: "index_notifications_on_match_id"
    t.index ["tennis_team_id"], name: "index_notifications_on_tennis_team_id"
    t.index ["user_id", "read"], name: "index_notifications_on_user_id_and_read"
    t.index ["user_id"], name: "index_notifications_on_user_id"
  end

  create_table "player_matches", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "date_label"
    t.string "division"
    t.string "league"
    t.string "line_label"
    t.string "match_label"
    t.string "opponents"
    t.string "partner"
    t.date "played_on"
    t.string "result"
    t.string "score"
    t.string "source"
    t.string "source_key"
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["user_id", "source", "source_key"], name: "index_player_matches_on_user_and_source_key", unique: true
    t.index ["user_id"], name: "index_player_matches_on_user_id"
  end

  create_table "score_reads", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "error"
    t.integer "input_tokens", default: 0
    t.integer "match_id", null: false
    t.string "model"
    t.integer "output_tokens", default: 0
    t.text "result_json"
    t.string "status", default: "ok", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["created_at"], name: "index_score_reads_on_created_at"
    t.index ["match_id"], name: "index_score_reads_on_match_id"
    t.index ["user_id"], name: "index_score_reads_on_user_id"
  end

  create_table "team_events", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.date "event_date", null: false
    t.string "kind", null: false
    t.string "location"
    t.text "notes"
    t.string "start_time"
    t.integer "tennis_team_id", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["tennis_team_id", "event_date"], name: "index_team_events_on_tennis_team_id_and_event_date"
    t.index ["tennis_team_id"], name: "index_team_events_on_tennis_team_id"
  end

  create_table "team_memberships", force: :cascade do |t|
    t.string "archived_season"
    t.datetime "created_at", null: false
    t.string "notification_preference", default: "every_update", null: false
    t.string "role", default: "player", null: false
    t.integer "tennis_team_id", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["archived_season"], name: "index_team_memberships_on_archived_season"
    t.index ["tennis_team_id"], name: "index_team_memberships_on_tennis_team_id"
    t.index ["user_id", "tennis_team_id"], name: "index_team_memberships_unique_active", unique: true, where: "archived_season IS NULL"
    t.index ["user_id"], name: "index_team_memberships_on_user_id"
  end

  create_table "team_subs", force: :cascade do |t|
    t.integer "added_by_id"
    t.datetime "created_at", null: false
    t.string "note"
    t.integer "tennis_team_id", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["tennis_team_id", "user_id"], name: "index_team_subs_on_tennis_team_id_and_user_id", unique: true
    t.index ["tennis_team_id"], name: "index_team_subs_on_tennis_team_id"
    t.index ["user_id"], name: "index_team_subs_on_user_id"
  end

  create_table "tennis_stats", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "defaults"
    t.integer "games_lost"
    t.integer "games_total"
    t.integer "games_won"
    t.integer "matches_lost"
    t.integer "matches_total"
    t.integer "matches_won"
    t.integer "sets_lost"
    t.integer "sets_total"
    t.integer "sets_won"
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.integer "year"
    t.index ["user_id"], name: "index_tennis_stats_on_user_id"
  end

  create_table "tennis_teams", force: :cascade do |t|
    t.boolean "archived", default: false, null: false
    t.datetime "created_at", null: false
    t.string "district"
    t.string "flight"
    t.string "gender"
    t.string "home_court"
    t.string "home_court_address"
    t.string "join_code"
    t.string "league_category", default: "USTA", null: false
    t.string "league_name"
    t.string "line_format"
    t.string "name"
    t.integer "next_season_team_id"
    t.string "playoff_level"
    t.decimal "rating"
    t.boolean "schedule_sync", default: false, null: false
    t.string "season_name"
    t.string "section"
    t.string "standings_style"
    t.date "start_date"
    t.string "stats_sheet_url"
    t.string "team_colors"
    t.string "team_type"
    t.string "tenniscores_url"
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.integer "usta_games_lost"
    t.integer "usta_games_won"
    t.decimal "usta_games_won_pct", precision: 5, scale: 2
    t.integer "usta_matches_played"
    t.integer "usta_points"
    t.integer "usta_sets_lost"
    t.integer "usta_sets_won"
    t.datetime "usta_summary_uploaded_at"
    t.datetime "usta_synced_at"
    t.index ["archived"], name: "index_tennis_teams_on_archived"
    t.index ["join_code"], name: "index_tennis_teams_on_join_code", unique: true
    t.index ["league_category"], name: "index_tennis_teams_on_league_category"
    t.index ["next_season_team_id"], name: "index_tennis_teams_on_next_season_team_id"
    t.index ["user_id"], name: "index_tennis_teams_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.boolean "admin", default: false, null: false
    t.datetime "beta_welcomed_at"
    t.decimal "court_report_rating", precision: 4, scale: 2
    t.integer "court_report_rating_lines", default: 0, null: false
    t.datetime "created_at", null: false
    t.integer "days_visited", default: 0, null: false
    t.string "deltri_player_url"
    t.decimal "dynamic_rating"
    t.date "dynamic_rating_date"
    t.string "email"
    t.string "ical_url"
    t.datetime "last_seen_at"
    t.date "last_seen_on"
    t.datetime "last_sign_in_at"
    t.string "location"
    t.string "name"
    t.decimal "ntrp_rating"
    t.date "ntrp_rating_date"
    t.string "password_digest"
    t.string "phone"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.integer "sign_in_count", default: 0, null: false
    t.string "tennislink_person_id"
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "usta_lines", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "district"
    t.string "league"
    t.string "level"
    t.string "line_type"
    t.string "loser_1"
    t.string "loser_2"
    t.date "match_date"
    t.string "match_type", null: false
    t.integer "position"
    t.string "score"
    t.string "section"
    t.datetime "updated_at", null: false
    t.integer "uploaded_by_id"
    t.string "usta_match_id", null: false
    t.string "winner_1"
    t.string "winner_2"
    t.index ["match_date"], name: "index_usta_lines_on_match_date"
    t.index ["uploaded_by_id"], name: "index_usta_lines_on_uploaded_by_id"
    t.index ["usta_match_id", "match_type"], name: "index_usta_lines_on_usta_match_id_and_match_type", unique: true
  end

  add_foreign_key "availabilities", "matches"
  add_foreign_key "availabilities", "users"
  add_foreign_key "division_teams", "tennis_teams"
  add_foreign_key "external_events", "users"
  add_foreign_key "feature_votes", "users"
  add_foreign_key "feedbacks", "users"
  add_foreign_key "friendlies", "users", column: "organizer_id"
  add_foreign_key "friendly_scores", "friendlies"
  add_foreign_key "friendly_spots", "friendlies"
  add_foreign_key "friendly_spots", "users"
  add_foreign_key "join_requests", "tennis_teams"
  add_foreign_key "join_requests", "users"
  add_foreign_key "lineup_slots", "lineups"
  add_foreign_key "lineup_slots", "users"
  add_foreign_key "lineups", "matches"
  add_foreign_key "match_line_players", "match_lines"
  add_foreign_key "match_line_players", "users"
  add_foreign_key "match_lines", "matches"
  add_foreign_key "matches", "tennis_teams"
  add_foreign_key "notifications", "matches"
  add_foreign_key "notifications", "tennis_teams"
  add_foreign_key "notifications", "users"
  add_foreign_key "notifications", "users", column: "actor_id"
  add_foreign_key "player_matches", "users"
  add_foreign_key "score_reads", "matches"
  add_foreign_key "score_reads", "users"
  add_foreign_key "team_events", "tennis_teams"
  add_foreign_key "team_memberships", "tennis_teams"
  add_foreign_key "team_memberships", "users"
  add_foreign_key "team_subs", "tennis_teams"
  add_foreign_key "team_subs", "users"
  add_foreign_key "tennis_stats", "users"
  add_foreign_key "tennis_teams", "users"
  add_foreign_key "usta_lines", "users", column: "uploaded_by_id", on_delete: :nullify
end
