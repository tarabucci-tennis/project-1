# Beta feedback from the Feedback pill popup and the welcome card (Tara, Nov 24 2026).
# Signed-in members only (Tara, Nov 30 2026): spam bots were posting from the public home
# page without an account, under typed names like "RobertMah".
class FeedbacksController < ApplicationController
  rate_limit to: 10, within: 1.hour, only: :create, by: -> { current_user&.id || request.remote_ip },
             with: -> { redirect_back fallback_location: root_path, alert: "Thanks! That's a lot of feedback at once. Please try again a bit later." }

  before_action :require_sign_in, only: :create

  before_action :require_admin, only: %i[index destroy]

  # POST /feedback
  def create
    # "Send anonymously": keep no account and no name with the message.
    anon = params[:anonymous] == "1"
    fb = Feedback.new(message: params[:message].to_s.strip, anonymous: anon,
                      user: (current_user unless anon), page: safe_page)
    if fb.save
      current_user.update_column(:beta_welcomed_at, Time.current) unless current_user.beta_welcomed_at
      redirect_back fallback_location: root_path, notice: "Thank you! Your feedback was sent."
    else
      redirect_back fallback_location: root_path, alert: "Please type a message first."
    end
  end

  # GET /admin/feedback
  def index
    @feedbacks = Feedback.includes(:user).order(created_at: :desc).limit(500)
    @votes = FeatureVote.includes(:user).order(:created_at).group_by(&:feature)
  end

  # DELETE /admin/feedback/:id — an admin removes a message (spam, Tara Dec 3 2026).
  def destroy
    Feedback.find_by(id: params[:id])&.destroy
    redirect_to admin_feedback_path, notice: "Message deleted."
  end

  # PATCH /beta/welcomed: "Got it" on the one-time welcome card.
  def welcomed
    current_user&.update_column(:beta_welcomed_at, Time.current)
    redirect_back fallback_location: teams_path
  end

  private

  def require_sign_in
    redirect_to login_path, alert: "Please sign in to send feedback." unless current_user
  end

  # The page they were on, as a path only (no other sites, no query strings).
  def safe_page
    uri = URI.parse(request.referer.to_s)
    uri.host.nil? || uri.host == request.host ? uri.path.presence : nil
  rescue URI::InvalidURIError
    nil
  end
end
