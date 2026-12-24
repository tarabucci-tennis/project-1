# A player's private thumbs up or down on one part of the site (Tara, Dec 24
# 2026). Other players never see votes or totals; admins read them on
# /admin/feedback. The question shows at the bottom of the pages listed here
# (shared/_feature_vote, from the main layout), so to ask about another
# feature, add a line to FEATURES.
class FeatureVote < ApplicationRecord
  Feature = Struct.new(:name, :question, :pages, keyword_init: true)

  FEATURES = {
    "my_teams" => Feature.new(name: "My Teams", question: "Do you like the My Teams page?", pages: %w[teams#index]),
    "team_page" => Feature.new(name: "Team page", question: "Do you like the team page?", pages: %w[teams#show]),
    "add_scores" => Feature.new(name: "Adding scores", question: "Do you like how you add scores?",
                                pages: %w[matches#edit_my_line matches#read_score matches#edit_results matches#read_scores]),
    "opponent_preview" => Feature.new(name: "Other team preview", question: "Do you like this preview of the other team?", pages: %w[matches#preview]),
    "set_lineup" => Feature.new(name: "Set lineup", question: "Do you like how you set a lineup?", pages: %w[lineups#edit]),
    "profile" => Feature.new(name: "Player profile and stats", question: "Do you like the player profile?", pages: %w[profiles#show profiles#player]),
    "friendlies" => Feature.new(name: "Friendlies and round robins", question: "Do you like friendlies and round robins here?",
                                pages: %w[friendlies#index friendlies#show])
  }.freeze

  belongs_to :user

  validates :feature, inclusion: { in: FEATURES.keys }, uniqueness: { scope: :user_id }
  validates :liked, inclusion: { in: [ true, false ] }

  # The feature a page asks about, or nil for pages that don't ask.
  def self.feature_for(controller, action)
    FEATURES.find { |_key, f| f.pages.include?("#{controller}##{action}") }&.first
  end
end
