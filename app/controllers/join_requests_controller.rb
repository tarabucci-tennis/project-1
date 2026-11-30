# "Ask to join" (Tara, Nov 30 2026). Find a Team used to add anyone to any team on
# the spot (it handed out the team's join link), so a spam account could join a
# team and see its roster, lineups and scores. Now it asks; a captain decides.
class JoinRequestsController < ApplicationController
  before_action :require_login
  rate_limit to: 10, within: 1.hour, only: :create, by: -> { current_user&.id || request.remote_ip },
             with: -> { redirect_to find_team_path, alert: "That's a lot of requests at once. Please try again later." }

  # POST /teams/:id/ask-to-join
  def create
    team = TennisTeam.find_by(id: params[:id])
    return redirect_to(find_team_path, alert: "Team not found.") unless team
    if team.team_memberships.active.exists?(user: current_user)
      return redirect_to(team_path(team), notice: "You're already on #{team.name}!")
    end

    request = JoinRequest.find_or_initialize_by(user: current_user, tennis_team: team)
    request.update!(status: "pending", decided_by: nil, decided_at: nil) unless request.pending? && request.persisted?
    redirect_to find_team_path(q: params[:q].presence),
                notice: "Request sent. A captain of #{team.name} will approve it, then the team shows on My Teams."
  end

  # PATCH /join-requests/:id/approve
  def approve
    decide { |req| req.approve!(by: current_user) }
  end

  # PATCH /join-requests/:id/decline
  def decline
    decide { |req| req.decline!(by: current_user) }
  end

  private

  def decide
    req = JoinRequest.includes(:user, :tennis_team).find_by(id: params[:id])
    return redirect_to(teams_path, alert: "That request is gone.") unless req
    team = req.tennis_team
    return redirect_to(teams_path, alert: "Only the team's captains can do that.") unless team.can_approve_joins?(current_user)
    return redirect_to(team_path(team), notice: "Already handled.") unless req.pending?

    name = req.user.name
    yield req
    verb = req.status == "approved" ? "added to" : "not added to"
    redirect_to team_path(team, anchor: "join-requests"), notice: "#{name} #{verb} #{team.name}."
  rescue UserMerge::Refused => e
    redirect_to team_path(team, anchor: "join-requests"), alert: e.message
  end

  def require_login
    redirect_to login_path, alert: "Please sign in first." unless current_user
  end
end
