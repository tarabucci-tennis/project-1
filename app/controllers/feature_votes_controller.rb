# Saves a private thumbs up or down (see FeatureVote). Signed-in players only.
class FeatureVotesController < ApplicationController
  before_action :require_sign_in

  # POST /feature-votes. Tapping the thumb you already picked takes it back.
  def create
    feature = params[:feature].to_s
    return head :unprocessable_entity unless FeatureVote::FEATURES.key?(feature) && %w[up down].include?(params[:vote])

    liked = params[:vote] == "up"
    vote = FeatureVote.find_or_initialize_by(user: current_user, feature: feature)
    if vote.persisted? && vote.liked == liked
      vote.destroy!
    else
      vote.update!(liked: liked)
    end

    # Only the little question updates, so scores or a lineup being typed on
    # the same page are never lost.
    if turbo_frame_request?
      render partial: "shared/feature_vote", locals: { feature: feature }
    else
      redirect_back fallback_location: teams_path
    end
  end

  private

  def require_sign_in
    redirect_to login_path, alert: "Please sign in first." unless current_user
  end
end
