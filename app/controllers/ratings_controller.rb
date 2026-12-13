# The Ratings pages: every player's USTA match history (partners, opponents,
# scores). Fed automatically by scores entered on Court Report; captains can
# also upload TennisLink "Individual Result" files for older matches.
# Uploads only ever add lines.
#
# Hidden Oct 16 2026 (many USTA matches missing); OPEN to every signed-in member
# again since Dec 13 2026 (Tara chose "Open the Ratings pages to all") so each
# player can see her own Court Report estimate. Set PUBLIC = false to hide it.
class RatingsController < ApplicationController
  MAX_BYTES = 2.megabytes
  PUBLIC = true

  before_action :require_login
  before_action :require_open
  before_action :require_uploader, only: [ :new, :create ]
  helper_method :can_upload?, :show_estimates?, :show_own_estimate?

  # GET /ratings — everyone with saved USTA history.
  # Players tab: everyone ranked by win %. Teams tab: one dropdown per USTA
  # team I'm on, its active roster ranked the same way.
  def index
    summaries = RatingsHistory.player_summaries
    @players = RatingsHistory.rank(summaries)
    by_key = summaries.index_by { |s| s.name.downcase.squish }
    @me = by_key[current_user.name.to_s.downcase.squish]
    @me = nil unless @me&.lines&.positive?

    # USTA only: that's all the Ratings history covers.
    teams = TennisTeam.usta.where(id: current_user.team_memberships.active.select(:tennis_team_id))
                      .reject(&:archived?).sort_by { |t| t.name.to_s.downcase }
    @teams = teams.map do |team|
      roster = team.team_memberships.active.includes(:user).map(&:user).compact.uniq
      rows = roster.map do |u|
        by_key[u.name.to_s.downcase.squish] ||
          RatingsHistory::PlayerSummary.new(name: u.name, wins: 0, losses: 0)
      end
      [ team, RatingsHistory.rank(rows) ]
    end

    names = @players.map(&:name) + @teams.flat_map { |_, rows| rows.map(&:name) }
    @users_by_name = users_by_name(names)
    @estimates = RatingEstimate.new(RatingsHistory.lines) if show_estimates?
  end

  # GET /ratings/player?name=Jane+Smith — one player's card + history.
  def show
    @name = params[:name].to_s.squish
    lines = RatingsHistory.lines
    @entries = @name.present? ? lines.filter_map { |l| l.entry_for(@name) }.sort_by { |e| e.match_date || Date.new(1900) }.reverse : []
    return redirect_to(ratings_path, alert: "No USTA history saved for that player yet.") if @entries.empty?
    # Show the name the way TennisLink prints it.
    @name = @entries.first.line.players.find { |n| n.downcase.squish == @name.downcase } || @name
    @user = users_by_name([ @name ])[@name.downcase]
    @wins = @entries.count(&:won)
    @losses = @entries.size - @wins
    @estimate = RatingEstimate.new(lines)[@name] if show_own_estimate?
  end

  # GET /ratings/upload
  def new
  end

  # POST /ratings/upload — save an Individual Result file.
  def create
    file = params[:file]
    return redirect_to(ratings_upload_path, alert: "Choose your USTA results file first.") if file.blank?
    return redirect_to(ratings_upload_path, alert: "That file is too big to be a TennisLink export.") if file.size > MAX_BYTES

    html = file.read.to_s.force_encoding("UTF-8").scrub
    result = UstaResultsParser.parse(html)
    if result.leagues.empty?
      return redirect_to ratings_upload_path,
                         alert: "No results found in that file. On TennisLink open your Individual Player Record and tap \"Send To Excel\"."
    end

    counts = UstaLine.import(result, uploaded_by: current_user)
    target = result.player_name.present? ? ratings_player_path(name: result.player_name) : ratings_path
    notice = "Saved #{counts[:added]} new #{'line'.pluralize(counts[:added])}."
    notice += " #{counts[:existing]} were already saved from a teammate's file." if counts[:existing].positive?
    redirect_to target, notice: notice
  rescue StandardError => e
    redirect_to ratings_upload_path, alert: "Couldn't read that file (#{e.message})."
  end

  private

  # The Court Report rating estimate: admins only for now (RatingEstimate::SHOW_TO_EVERYONE).
  def show_estimates?
    RatingEstimate.visible_to?(current_user)
  end

  # A player always sees her own estimate on her own page (Tara, Dec 13 2026).
  def show_own_estimate?
    RatingEstimate.visible_for?(current_user, @name)
  end

  def require_open
    return if PUBLIC || current_user&.admin?
    redirect_to teams_path, alert: "Ratings aren't available yet."
  end

  def require_login
    redirect_to login_path, alert: "Please sign in first." unless current_user
  end

  # Uploading TennisLink files is a captain's option (plus admins).
  def can_upload?
    return false unless current_user
    current_user.admin? ||
      TeamMembership.active.leaders.exists?(user: current_user) ||
      TennisTeam.exists?(user: current_user)
  end

  def require_uploader
    redirect_to ratings_path, alert: "Uploading TennisLink files is a captain option." unless can_upload?
  end

  # Court Report users whose name matches, keyed by lowercased name — used for
  # their USTA level and profile link.
  def users_by_name(names)
    keys = names.map { |n| n.to_s.downcase.squish }.uniq
    return {} if keys.empty?
    User.where("LOWER(name) IN (?)", keys).index_by { |u| u.name.downcase.squish }
  end
end
