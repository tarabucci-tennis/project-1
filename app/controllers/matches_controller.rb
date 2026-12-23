class MatchesController < ApplicationController
  before_action :require_login
  before_action :set_team
  before_action :require_membership
  before_action :require_results_editor, only: [ :edit_results, :update_results, :read_scores ]

  def index
    # Same default as the team page: open the newest linked season.
    latest = @team.latest_season_team
    if params[:season].blank? && latest != @team && latest.team_memberships.exists?(user: current_user)
      return redirect_to team_matches_path(latest)
    end
    @matches = @team.matches.chronological
    @is_captain = @team.captain?(current_user)
    seasons = @team.season_teams.select { |t| t == @team || t.team_memberships.exists?(user: current_user) }
    @season_teams = seasons.size < 2 ? [] : seasons
  end

  def show
    @match = @team.matches.find(params[:id])
    @lineup = @match.lineup
    @is_captain = @team.captain?(current_user) || @team.user_id == current_user.id
    @can_enter_results = @team.can_enter_results?(current_user)
    # Players on a line enter just their own line; captains use the full form.
    @can_enter_my_line = !@can_enter_results && @match.started? &&
      (@match.on_a_line?(current_user) || @match.can_add_my_score?(current_user))
    @my_availability = @match.availability_for(current_user)

    if @lineup&.published?
      @slots = @lineup.lineup_slots.includes(:user).order(position: :asc)
    end
  end

  # GET /teams/:team_id/matches/:id/preview — the other team at a glance
  # (players, levels, records, last 5, usual partners and lines), from data
  # already on Court Report. Facts only, no odds.
  def preview
    @match = @team.matches.find(params[:id])
    return redirect_to(team_match_path(@team, @match), alert: "This match has no opponent yet.") if @match.opponent.blank?

    @scout = OpponentScout.new(@team, @match.opponent)
    dt = @scout.standing
    @roster_division_team = dt if dt&.source_url.present?
  end

  def new
    unless @team.captain?(current_user)
      return redirect_to team_matches_path(@team), alert: "Only captains can add matches."
    end
    @match = @team.matches.new(playoff_level: @team.playoff_level)
  end

  def create
    unless @team.captain?(current_user)
      return redirect_to team_matches_path(@team), alert: "Only captains can add matches."
    end

    @match = @team.matches.new(match_params)
    if @match.save
      redirect_to team_matches_path(@team), notice: "Match added to schedule."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @match = @team.matches.find(params[:id])
    unless @team.captain?(current_user) || current_user.admin?
      redirect_to team_path(@team), alert: "Only captains can edit match details."
    end
  end

  def update
    @match = @team.matches.find(params[:id])
    unless @team.captain?(current_user) || current_user.admin?
      return redirect_to team_path(@team), alert: "Only captains can edit match details."
    end

    if @match.update(match_params)
      redirect_to team_path(@team), notice: "Match updated."
    else
      flash.now[:alert] = @match.errors.full_messages.join(", ")
      render :edit, status: :unprocessable_entity
    end
  end

  def edit_results
    @match = @team.matches.find(params[:id])
    load_results_form
  end

  # POST /teams/:team_id/matches/:id/read_scores — the captain's Enter scores
  # takes one screenshot and every line opens filled in (Tara, Dec 11 2026:
  # "This is getting a little bit too complicated"). Nothing saves until Save.
  # Same paid reader and caps as a player's read_score.
  def read_scores
    @match = @team.matches.find(params[:id])
    load_results_form
    result = ScoreReader.new(user: current_user, match: @match, file: params[:screenshot]).call
    if result.ok
      filled = prefill_lines_from_read(result.read)
      @read_lines = result.read.lines
      flash.now[:notice] = filled.positive? ? "Read it! #{filled} #{'line'.pluralize(filled)} filled in. Check them, then tap Save results." :
        "Read it, but couldn't match the lines. Here's what it says; please type the scores."
    else
      flash.now[:alert] = result.message
    end
    render :edit_results
  end

  # GET /teams/:team_id/matches/:id/my_line — a player enters just her own
  # line's score (Tara, Nov 17 2026). Her line = the one she's on in the
  # saved scores, or in the posted lineup. Captains can still change it all.
  def edit_my_line
    @match = @team.matches.find(params[:id])
    load_my_line_form
  end

  # POST /teams/:team_id/matches/:id/read_score — a screenshot or photo of the
  # scorecard; Claude reads it and the form opens filled in (nothing saves
  # until she taps Save). Paid, so ScoreReader caps it (Tara, Dec 8 2026).
  def read_score
    @match = @team.matches.find(params[:id])
    return if load_my_line_form

    result = ScoreReader.new(user: current_user, match: @match, file: params[:screenshot]).call
    if result.ok
      @prefill = prefill_from_read(result.read)
      flash.now[:notice] = @prefill[:found] ? "Read it! Check your score below, then tap Save." :
        "Read it, but I couldn't find your name. Here's what it says; please pick your line and type your score."
    else
      flash.now[:alert] = result.message
    end
    render :edit_my_line
  end

  def update_my_line
    @match = @team.matches.find(params[:id])
    data = params[:line] || {}
    @line = my_line_for(@match, current_user)
    unless @line
      # She claims an open line (no score, no players yet).
      return redirect_to(team_match_path(@team, @match), alert: "Scores can be added once the match day comes.") unless @match.started?
      prepare_open_lines(@match)
      @line = @match.open_lines.find { |l| l.position == data[:position].to_i }
      unless @line
        return redirect_to(my_line_team_match_path(@team, @match),
                           alert: data[:position].present? ? "Someone just took that line. Please pick another." : "Please pick your line.")
      end
    end

    mode = LineScoring.mode_for(@team)
    ActiveRecord::Base.transaction do
      sets = (1..3).map { |n| set_string(data, n, @line.public_send("set#{n}_score")) }
      result = data[:result].presence || LineScoring.line_result(LineScoring.parse_sets(sets), mode)
      @line.update!(result: result, set1_score: sets[0], set2_score: sets[1], set3_score: sets[2],
                    opponents: data[:opponents].to_s.strip.presence,
                    entered_by: current_user, entered_at: Time.current)

      # Players: always her; her partner as picked (doubles).
      ids = [ current_user.id ]
      ids << data[:partner_id].to_i if @line.line_type == "doubles" && data[:partner_id].present?
      @line.match_line_players.where.not(user_id: ids).destroy_all
      ids.uniq.each { |id| @line.match_line_players.find_or_create_by!(user_id: id) }

      fill_team_result(@match, mode)
    end

    redirect_to team_match_path(@team, @match), notice: "Saved your line. Thanks!"
  rescue ActiveRecord::RecordInvalid => e
    redirect_to my_line_team_match_path(@team, @match), alert: "Couldn't save: #{e.message}"
  end

  def update_results
    @match = @team.matches.find(params[:id])

    mode = LineScoring.mode_for(@team)
    ActiveRecord::Base.transaction do
      line_summaries = []

      # Each line: scores come as two number boxes per set (ours / theirs),
      # or the older "6-3" text. W/L is what was tapped, or — if nothing was
      # tapped — worked out from the score by the league's rule.
      if params[:lines].present?
        params[:lines].each do |line_id, line_data|
          line = @match.match_lines.find(line_id)
          sets = (1..3).map { |n| set_string(line_data, n, line.public_send("set#{n}_score")) }
          result = line_data[:result].presence ||
                   LineScoring.line_result(LineScoring.parse_sets(sets), mode)
          line.assign_attributes(
            result: result,
            set1_score: sets[0], set2_score: sets[1], set3_score: sets[2],
            opponents: line_data[:opponents].to_s.strip.presence
          )
          # Who entered it ("Entered by Tara · Nov 18"), only when the score changed.
          if (line.changed & %w[result set1_score set2_score set3_score]).any?
            line.entered_by = current_user
            line.entered_at = Time.current
          end
          line.save!
          line_summaries << { result: result, sets: LineScoring.parse_sets(sets) }

          # Update players on this line
          line.match_line_players.destroy_all
          if line_data[:player_ids].present?
            line_data[:player_ids].reject(&:blank?).uniq.each do |player_id|
              line.match_line_players.create!(user_id: player_id)
            end
          end
        end
      end

      # Overall result: what was tapped, or worked out from the lines.
      result = params[:match_result].presence || LineScoring.match_result(line_summaries, mode)
      @match.update!(result: result)

      # Score summary from the lines ("3-2"), as before.
      if @match.match_lines.where.not(result: nil).any?
        @match.update!(score_summary: "#{@match.lines_won}-#{@match.lines_lost}")
      end
    end

    # Ratings update the instant a result is saved.
    RatingCalculator.recompute!

    redirect_to team_path(@team), notice: "Match results saved!"
  rescue ActiveRecord::RecordInvalid => e
    redirect_to edit_results_team_match_path(@team, @match), alert: "Error saving results: #{e.message}"
  end

  def captain
    unless @team.captain?(current_user)
      return redirect_to team_matches_path(@team), alert: "Only captains can view this."
    end

    @matches = @team.matches.chronological
    @members = @team.members.order(:name)
    @availability_map = build_availability_map
  end

  private

  # Who can be picked on Enter scores, in the order people look for them:
  # this match's lineup, then the current roster, then subs. Archived
  # (past-season) players are left out unless they're already on a line.
  def player_groups(match)
    lineup_ids = match.lineup ? match.lineup.lineup_slots.where.not(user_id: nil).pluck(:user_id) : []
    on_lines = match.match_lines.flat_map { |l| l.players.to_a }
    roster = @team.team_memberships.active.includes(:user).map(&:user).compact
    subs = @team.team_subs.includes(:user).map(&:user).compact
    by_name = ->(list) { list.uniq(&:id).sort_by { |u| u.name.to_s.downcase } }

    lineup = by_name.call((roster + subs + on_lines + User.where(id: lineup_ids).to_a).select { |u| lineup_ids.include?(u.id) })
    seen = lineup.map(&:id)
    rest_roster = by_name.call(roster).reject { |u| seen.include?(u.id) }
    seen += rest_roster.map(&:id)
    rest_subs = by_name.call(subs + on_lines).reject { |u| seen.include?(u.id) }
    [ [ "In the lineup", lineup ], [ "Roster", rest_roster ], [ "Subs & others", rest_subs ] ].reject { |_, list| list.empty? }
  end

  # The line `user` plays on in `match`: from the saved scores, or from the
  # posted lineup (blank lines are made in the team's format, as Enter
  # Results does). nil if she isn't on a line.
  def my_line_for(match, user)
    line = match.match_lines.joins(:match_line_players).find_by(match_line_players: { user_id: user.id })
    return line if line
    return nil unless match.lineup&.published? && match.lineup.lineup_slots.exists?(user_id: user.id)

    rebuild_unused_lines(match) if wrong_layout?(match)
    build_default_lines(match) if match.match_lines.empty?
    populate_players_from_lineup(match)
    match.match_lines.joins(:match_line_players).find_by(match_line_players: { user_id: user.id })
  end

  # Partner choices: the current partner first, then the roster, then subs.
  def partner_options(line)
    current = line ? line.match_line_players.includes(:user).map(&:user).compact : []
    roster = @team.team_memberships.active.includes(:user).map(&:user).compact
    subs = @team.team_subs.includes(:user).map(&:user).compact
    (current + roster.sort_by { |u| u.name.to_s.downcase } + subs.sort_by { |u| u.name.to_s.downcase })
      .uniq(&:id).reject { |u| u.id == current_user.id }
  end

  # Once every line that has players has a W/L, fill in the team result —
  # but never over a result someone already set.
  def fill_team_result(match, mode)
    # A team result that came from the league (e.g. USTA points per position)
    # stays as it is: one player's line must never rewrite it.
    return if match.result.present?
    lines = match.match_lines.reload.includes(:match_line_players).to_a
    if lines.any? { |l| l.result.present? }
      match.update!(score_summary: "#{lines.count(&:won?)}-#{lines.count(&:lost?)}")
    end
    played = lines.select { |l| l.match_line_players.any? || l.scored? }
    return if played.empty? || played.any? { |l| l.result.blank? }
    # Wait for the full match: as many decided lines as the league plays
    # (a half-posted lineup mustn't decide the team result early).
    return if played.size < default_line_types(match).size

    summary = played.map { |l| { result: l.result, sets: LineScoring.parse_sets([ l.set1_score, l.set2_score, l.set3_score ]) } }
    result = LineScoring.match_result(summary, mode)
    match.update!(result: result) if result
  end

  # One set as "ours-theirs" from the two number boxes (setN_ours /
  # setN_theirs), falling back to a "6-3" text box (setN_score). Keeps the
  # saved text (e.g. "7-6(5)") when the numbers weren't changed.
  def set_string(data, n, saved)
    ours = data["set#{n}_ours"]
    theirs = data["set#{n}_theirs"]
    return data["set#{n}_score"].presence if ours.nil? && theirs.nil?
    ours = ours.to_s.strip
    theirs = theirs.to_s.strip
    return nil if ours.blank? && theirs.blank?
    typed = "#{ours.presence || 0}-#{theirs.presence || 0}"
    saved_nums = saved.to_s.scan(/\d+/).first(2)
    saved.present? && saved_nums == [ ours.presence || "0", theirs.presence || "0" ] ? saved : typed
  end

  # Lines in the team's format. Singles take the first positions, doubles
  # follow (positions are unique per match).
  # Lines, players and the screenshot box for Enter scores.
  def load_results_form
    @members = @team.members.order(:name)

    # Build empty lines if none exist yet, in the team's format (USTA 1S+4D,
    # Tri-Level 3 doubles, Del-Tri / Cup 6 doubles). Lines built earlier in
    # the wrong format are rebuilt as long as nothing was entered on them.
    rebuild_unused_lines(@match) if wrong_layout?(@match)
    build_default_lines(@match) if @match.match_lines.empty?

    # Pre-populate player dropdowns from the published lineup so captains
    # don't have to re-pick the same names they already set in Set Lineup.
    # Only runs for match_lines that currently have ZERO players — once the
    # captain has saved at least one player on a line, we respect their
    # choice and don't auto-fill anymore (so subs stick).
    populate_players_from_lineup(@match) if @match.lineup&.published?

    @match_lines = @match.match_lines.includes(:players).order(position: :asc).to_a
    @player_groups = player_groups(@match)
    @prefill_players = {}
    @can_read_screenshot = ScoreReader.configured? && !@match.line_scores_in?
  end

  # Fills the (unsaved) lines from a read: sets, W/L, opponents, our players
  # by name. Returns how many lines were filled.
  def prefill_lines_from_read(read)
    people = @player_groups.flat_map { |_, ppl| ppl }.uniq
    read.lines.count do |rl|
      line = @match_lines.find { |l| l.position == read_position(rl) }
      next false unless line

      sets = Array(rl["sets"]).first(3).map { |st| "#{st['ours'].to_i}-#{st['theirs'].to_i}" }
      line.set1_score, line.set2_score, line.set3_score = sets[0], sets[1], sets[2]
      line.result = rl["our_result"] if %w[win loss].include?(rl["our_result"])
      opp = Array(rl["their_players"]).join(" / ").presence
      line.opponents = opp if opp
      ids = Array(rl["our_players"]).filter_map { |n| people.find { |u| UstaPlayerResultsImport.same_person?(u.name, n) }&.id }
      @prefill_players[line.id] = ids if ids.any?
      true
    end
  end

  # Sets @line (or @open_lines) for her score form. Redirects and returns
  # true when there's nothing she can fill in.
  def load_my_line_form
    @line = my_line_for(@match, current_user)
    unless @line
      # Not on a line (no lineup posted, Tara Dec 8 2026): pick an open line.
      unless @match.started?
        redirect_to(team_match_path(@team, @match), alert: "Scores can be added once the match day comes.")
        return true
      end
      prepare_open_lines(@match)
      @open_lines = @match.open_lines.sort_by(&:position)
      if @open_lines.empty?
        redirect_to(team_match_path(@team, @match), alert: "Every line already has a score or players. Ask your captain to change it.")
        return true
      end
    end
    @partner_options = partner_options(@line)
    @can_read_screenshot = ScoreReader.configured? && !@match.line_scores_in?
    false
  end

  # What a screenshot read means for HER line: position, sets, partner,
  # opponents, W/L. found: false when her name isn't on it.
  def prefill_from_read(read)
    lines = read.lines
    mine = lines.find { |l| Array(l["our_players"]).any? { |n| UstaPlayerResultsImport.same_person?(n, current_user.name) } }
    return { found: false, lines: lines } unless mine

    partner_name = Array(mine["our_players"]).reject { |n| UstaPlayerResultsImport.same_person?(n, current_user.name) }.first
    partner = partner_name && @partner_options.find { |u| UstaPlayerResultsImport.same_person?(u.name, partner_name) }
    {
      found: true, lines: lines,
      position: read_position(mine),
      sets: Array(mine["sets"]).first(3).map { |st| [ st["ours"], st["theirs"] ] },
      partner_id: partner&.id,
      opponents: Array(mine["their_players"]).join(" / ").presence,
      result: (mine["our_result"] if %w[win loss].include?(mine["our_result"]))
    }
  end

  def read_position(line)
    plan = @team.lineup_slot_plan.keys
    singles = plan.count { |(t, _)| t == "singles" }
    if line["line_type"] == "singles"
      line["line_number"].to_i
    else
      level = line["line_label"].to_s[/\d\.\d/]
      by_level = level && (1..plan.size).find { |p| @team.doubles_line_level(p) == level }
      singles + (by_level || line["line_number"].to_i)
    end
  end

  # Lines to claim: the league's usual lines, made if the match has none (or
  # its unused lines are the wrong layout).
  def prepare_open_lines(match)
    rebuild_unused_lines(match) if wrong_layout?(match)
    build_default_lines(match) if match.match_lines.reload.empty?
    populate_players_from_lineup(match) if match.lineup&.published?
    match.match_lines.reset
  end

  def build_default_lines(match)
    default_line_types(match).each_with_index do |line_type, i|
      MatchLine.create!(match: match, line_type: line_type, position: i + 1)
    end
  end

  def default_line_types(match)
    plan = match.tennis_team.lineup_slot_plan.keys
    plan.select { |(t, _)| t == "singles" }.map(&:first) + plan.select { |(t, _)| t == "doubles" }.map(&:first)
  end

  def wrong_layout?(match)
    lines = match.match_lines.order(:position).to_a
    lines.any? && lines.map(&:line_type) != default_line_types(match)
  end

  def rebuild_unused_lines(match)
    # Players alone don't count: they're re-filled from the published lineup.
    unused = match.match_lines.none? { |l| l.scored? || l.opponents.present? }
    match.match_lines.destroy_all if unused
  end

  # Copy players from the published lineup into match_line_players, so the
  # Enter Results form shows pre-filled dropdowns instead of empty ones.
  #
  # Mapping: lineup_slot positions are 1-based within line_type (singles=1,
  # doubles=1..4). match_line positions are offset by the number of singles
  # lines because match_lines has a unique index on [match_id, position] —
  # so for USTA, lineup doubles pos 1 maps to match_line doubles pos 2, etc.
  #
  # Only populates match_lines that currently have ZERO players, so once
  # the captain has saved changes to a line (e.g. swapped in a sub), we
  # respect that and don't auto-overwrite on subsequent page loads.
  def populate_players_from_lineup(match)
    lineup = match.lineup
    return unless lineup

    singles_offset = match.match_lines.where(line_type: "singles").count

    # Lines that already had players before we start: those are the
    # captain's choice and stay as they are. (Checking "has players" inside
    # the loop skipped every doubles partner: the first name filled the line.)
    lines_with_players = match.match_lines.joins(:match_line_players).distinct.pluck(:id)

    lineup.lineup_slots.where.not(user_id: nil).find_each do |slot|
      match_line_position =
        if slot.line_type == "singles"
          slot.position
        else
          slot.position + singles_offset
        end

      match_line = match.match_lines.find_by(line_type: slot.line_type, position: match_line_position)
      next unless match_line
      next if lines_with_players.include?(match_line.id) # respect captain's edits
      next if match_line.match_line_players.exists?(user_id: slot.user_id)

      match_line.match_line_players.create!(user_id: slot.user_id)
    end
  end

  def set_team
    @team = TennisTeam.find_by(id: params[:team_id])
    redirect_to teams_path, alert: "Team not found." unless @team
  end

  def require_results_editor
    return if @team.can_enter_results?(current_user)
    redirect_to team_path(@team), alert: "Only the team's captains can enter or change results."
  end

  def require_membership
    return if @team&.team_memberships&.exists?(user: current_user)
    redirect_to teams_path, alert: "You're not a member of this team."
  end

  def require_login
    redirect_to login_path, alert: "Please sign in first." unless current_user
  end

  def match_params
    params.require(:match).permit(:match_date, :match_time, :location, :opponent, :notes, :home_away, :playoff_level)
  end

  def build_availability_map
    # Build a hash: { user_id => { match_id => availability } }
    map = {}
    @members.each { |m| map[m.id] = {} }

    Availability.where(match: @matches, user: @members).find_each do |a|
      map[a.user_id] ||= {}
      map[a.user_id][a.match_id] = a
    end

    map
  end
end
