class TeamsController < ApplicationController
  before_action :require_login

  def index
    all_teams = current_user.member_teams.includes(:matches, :team_memberships)
    # People waiting on "Ask to join" for teams this person can approve (Nov 30 2026).
    @join_waiting = JoinRequest.pending.includes(:tennis_team).to_a
                               .select { |r| r.tennis_team.can_approve_joins?(current_user) }
                               .group_by(&:tennis_team)

    # Archived teams drop out of the active view and into a "Past Seasons"
    # section; they stay full team records so their results are still viewable.
    active_teams   = all_teams.reject(&:archived?)
    @archived_teams = all_teams.select(&:archived?).sort_by { |t| [ t.start_date || Date.new(0), t.name.to_s ] }.reverse

    # Keyed by the league's real name ("USTA", "Inter-Club", "Del-Tri",
    # "Bux-Mont") so a new league appears on its own tab as soon as a team
    # is saved with that league_name — no code change needed.
    @teams_by_league = TennisTeam.group_by_league(active_teams)

    # Fallback: include teams Tara owns even if she has no team_membership row
    if @teams_by_league.values.flatten.empty? && current_user.tennis_teams.any?
      owned = current_user.tennis_teams.where(archived: false).order(start_date: :desc)
      @teams_by_league = TennisTeam.group_by_league(owned.to_a)
    end

    # My upcoming matches across all teams — powers the smaller cards
    # in the left column of "Coming Up". Show the next 14 calendar days,
    # inclusive of both today and the 14th day at any time. Using
    # end_of_day on the upper bound avoids a subtle bug where a match
    # stored at (say) 10:00 UTC on day 14 would fall 14.1 days out and
    # get filtered when Rails booted earlier in the morning.
    @my_teams = (@teams_by_league.values.flatten).uniq
    team_ids  = @my_teams.map(&:id)

    # Full list of upcoming matches (no upper bound, no count cap). Used
    # by the "See Full Schedule" popup modal at the bottom of the inline
    # list. Past matches are filtered out via PlayClock.today.beginning_of_day (Eastern)
    # which keeps today's match visible until midnight but drops yesterday
    # and earlier.
    @full_upcoming_matches = Match.where(tennis_team_id: team_ids)
                                  .where("match_date >= ?", PlayClock.today.beginning_of_day)
                                  .includes(:tennis_team, lineup: :lineup_slots)
                                  .order(match_date: :asc)
                                  .to_a

    # Coming Up: next 4 upcoming matches shown inline next to the calendar.
    # Tara's preference — keeps the left column balanced against the month
    # calendar on the right. If there are more than 4, the "See Full
    # Schedule" button reveals all of @full_upcoming_matches in a modal.
    @upcoming_matches = @full_upcoming_matches.first(4)

    # Teams where this person can set lineups and enter scores (captains,
    # co-captains; admins everywhere) — decides each Upcoming row's button.
    @captain_team_ids = if current_user.admin?
                          team_ids.to_a
    else
                          TeamMembership.where(user: current_user, tennis_team_id: team_ids, role: %w[captain co_captain]).pluck(:tennis_team_id)
    end

    # Build a hash of match_id => line_label for the current user's lineup positions
    @my_lineup_lines = {}
    @upcoming_matches.each do |match|
      next unless match.lineup&.published?
      slot = match.lineup.lineup_slots.detect { |s| s.user_id == current_user.id }
      @my_lineup_lines[match.id] = slot.line_label if slot
    end

    # ── Calendar data for the clickable month widget on the right ──
    #
    # Show the month that contains our next upcoming match (or today if
    # nothing upcoming). Support ?month=YYYY-MM to let users page forward
    # and back via the chevron arrows in the calendar header.
    anchor =
      if params[:month].present? && params[:month].match?(/\A\d{4}-\d{1,2}\z/)
        year, month = params[:month].split("-").map(&:to_i)
        Date.new(year, month, 1)
      else
        next_match = Match.where(tennis_team_id: team_ids)
                          .where("match_date >= ?", PlayClock.today)
                          .order(match_date: :asc).first
        (next_match&.match_date&.to_date || PlayClock.today)
      end

    @calendar_month = anchor.beginning_of_month
    @calendar_prev_month = (@calendar_month - 1.month).strftime("%Y-%m")
    @calendar_next_month = (@calendar_month + 1.month).strftime("%Y-%m")
    month_range = @calendar_month..@calendar_month.end_of_month

    # Matches in the visible month, keyed by date.
    matches_in_month = Match.where(tennis_team_id: team_ids)
                            .where(match_date: month_range.first.beginning_of_day..month_range.last.end_of_day)
                            .includes(:tennis_team)
    @calendar_matches_by_day = matches_in_month.group_by { |m| m.match_date.to_date }

    # Team events (practices / clinics / friendlies) in the visible month.
    @calendar_events_by_day = TeamEvent.where(tennis_team_id: team_ids, event_date: month_range)
                                       .includes(:tennis_team)
                                       .group_by(&:event_date)

    # Friendlies I organized or claimed a spot in.
    @calendar_friendlies_by_day = Friendly.involving(current_user).unarchived
                                          .where(starts_at: month_range.first.beginning_of_day..month_range.last.end_of_day)
                                          .includes(:spots)
                                          .group_by { |f| f.starts_at.to_date }

    # Friendlies & Clinics tab: everything coming up, not just this month.
    @upcoming_friendlies = Friendly.involving(current_user).unarchived.upcoming.includes(:spots, :organizer).order(:starts_at).to_a.reject(&:over?)
    @upcoming_team_events = TeamEvent.where(tennis_team_id: team_ids).upcoming.includes(:tennis_team).to_a
    # Friendlies tab, below what's coming up: the last few played, and who
    # you play friendlies with most.
    past_all = Friendly.involving(current_user).where("starts_at <= ?", PlayClock.now)
                       .includes(:spots, :scores).order(starts_at: :desc).limit(40).to_a.select(&:over?)
    @past_friendlies = past_all.reject(&:archived?)
    # "You play friendlies with" still counts archived ones: they were played.
    @friendly_partners = friendly_partner_counts(past_all)

    # Standings "Next match": calendar entries a captain added as a match
    # count too (Over Served's schedule is all calendar entries), and a team
    # with any of them has a schedule.
    @next_event_by_team = @upcoming_team_events.select(&:match_like?).reject(&:over?)
                                               .group_by(&:tennis_team_id).transform_values(&:first)
    @teams_with_events = TeamEvent.where(tennis_team_id: team_ids).where.not(kind: TeamEvent::KINDS).distinct.pluck(:tennis_team_id).to_set

    # Coming Up: matches, friendlies and clinics together, soonest first.
    @coming_up_items = (@full_upcoming_matches + @upcoming_friendlies.to_a + @upcoming_team_events)
                         .sort_by { |item| coming_up_time(item) }
  end

  def show
    @team = TennisTeam.includes(team_memberships: :user, matches: :lineup).find_by(id: params[:id])

    unless @team
      redirect_to teams_path, alert: "Team not found."
      return
    end

    unless member_of?(@team) || current_user.admin?
      redirect_to teams_path, alert: "You're not a member of that team."
      return
    end

    # A team with a later season opens on that newest season (Tara, Dec 8
    # 2026: Kiss My Ace → Kiss My Ace Winter). ?season=ID keeps an older one.
    latest = @team.latest_season_team
    if params[:season].blank? && latest != @team && (member_of?(latest) || current_user.admin?)
      redirect_to team_path(latest)
      return
    end
    @season_teams     = season_switch_teams(@team)

    @captain          = @team.captain
    active_memberships = @team.team_memberships.active.includes(:user)
    # Highest official USTA (NTRP) rating first; unrated players last, then by name.
    @roster           = active_memberships.sort_by { |m| [ -(m.user.ntrp_rating || 0).to_f, m.user.name.to_s.downcase ] }
    @minimums         = MatchMinimums.for(@team)
    @archived_rosters = @team.team_memberships.archived.includes(:user)
                             .group_by(&:archived_season)
                             .transform_values { |ms| ms.sort_by { |m| m.user.name.to_s.downcase } }
    @upcoming_matches = @team.matches.where("match_date >= ?", Time.current).order(match_date: :asc)
    @past_matches     = @team.matches
                             .where("match_date < ?", Time.current)
                             .includes(match_lines: { match_line_players: :user })
                             .order(match_date: :desc)
    @player_count     = active_memberships.count
    @is_captain       = @team.can_set_lineup?(current_user) || current_user.admin?
    @join_requests    = @team.can_approve_joins?(current_user) ? @team.join_requests.pending.includes(:user).order(:created_at).to_a : []
    @wins             = @team.matches.where(result: "win").count
    @losses           = @team.matches.where(result: "loss").count
    @ties             = @team.matches.where(result: "tie").count
    # Friendlies / clinics / anything added from the calendar: listed in the
    # schedule so it matches Calendar and Upcoming, never counted as a match.
    @upcoming_events  = @team.team_events.upcoming.to_a
    @sched            = schedule_counts(@team, @upcoming_events)
    @division_teams   = @team.division_teams.ranked
    @doubles_pairs    = DoublesPairs.new(@team)
    # Opponent name => its standings row, so schedule/results can open that
    # team's roster pop-up (only teams whose league site we can read).
    @division_by_name = @division_teams.select { |dt| dt.source_url.present? }
                                       .index_by { |dt| dt.name.to_s.strip.downcase.gsub(/\s+/, " ") }

    # Playoff run — shown as extra segments next to Schedule/Results. A stage
    # (Districts → Sectionals → Nationals) appears once the team reaches it:
    # it has matches at that stage, or the team's current level is that stage.
    @playoff_matches = @team.matches.where.not(playoff_level: [ nil, "" ])
                            .includes(match_lines: { match_line_players: :user })
                            .order(match_date: :asc)
                            .to_a
    @playoff_by_level = @playoff_matches.group_by(&:playoff_level)
    @playoff_stages = TennisTeam::PLAYOFF_LEVELS.select do |lvl|
      @playoff_by_level.key?(lvl) || @team.playoff_level == lvl
    end

    # Build combined standings. Del-Tri (Local) and Inter-Club (Cup) are both
    # scored by points (games/lines won), pulled from their tenniscores pages.
    # "points" (Del-Tri, Inter-Club) · "win_loss" (Bux-Mont) · "usta" (TennisLink)
    @standings_layout = @team.standings_layout
    @is_points_league = @standings_layout == "points"
    @standings = []

    if @standings_layout == "win_loss"
      # Bux-Mont: W/L/T with line wins and games lost, scraped from the
      # public division table. Our own row comes from the same source, so
      # it stays consistent with every opponent's.
      self_key = @team.name.to_s.strip.downcase
      @standings = @division_teams.map do |dt|
        { id: dt.id, name: dt.name, wins: dt.wins, losses: dt.losses, ties: dt.ties,
          line_wins: dt.points, games_lost: dt.games_lost,
          is_self: dt.name.to_s.strip.downcase == self_key,
          drilldown: dt.source_url.present? }
      end
      # Bux-Mont standings order (EAST Rule I): most match wins first, then
      # fewest losses, then the tiebreakers — most line/court wins, then
      # fewest total games lost — and finally name so it's stable. The plain
      # `ranked` scope only breaks ties alphabetically, which mis-ranked teams
      # level on record (e.g. Frog Hollow Platinum lost fewer games than
      # Advantage Slice Girls, so it should sit above it).
      @standings.sort_by! { |s|
        [ -s[:wins].to_i, s[:losses].to_i, -s[:line_wins].to_i, s[:games_lost].to_i, s[:name].to_s.downcase ]
      }
    elsif @is_points_league
      # Del-Tri uses points (total games won across the season).
      if @division_teams.any?
        # Real league table, scraped from the public Del-Tri site. Points come
        # straight from the source, so every team — including ours — is accurate.
        self_key = @team.name.to_s.strip.downcase
        @standings = @division_teams.map do |dt|
          { id: dt.id, name: dt.name, points: dt.wins,
            is_self: dt.name.to_s.strip.downcase == self_key,
            drilldown: dt.source_url.present? }
        end
      else
        # Fallback before the first standings sync: estimate our points from
        # entered match scores so the tab isn't empty.
        my_points = @team.matches.where.not(score_summary: nil).sum { |m|
          m.score_summary.to_s.split("-").first.to_i
        }
        @standings << { name: @team.name, points: my_points, is_self: true }
      end
      @standings.sort_by! { |s| [ -s[:points], s[:name] ] }
    else
      # USTA-style standings (matches the TennisLink layout):
      #   Team · Matches Played · Points · Sets Won · Sets Lost · Games Won · Games Lost · Games Won %
      #
      # Our team's stats are computed live from match_lines as results
      # are entered. Division opponents currently show zeros — that data
      # isn't tracked yet. When we either (a) start scraping TennisLink
      # or (b) let captains manually enter opponent standings, it'll
      # populate the same row format.
      # Our row: USTA's published numbers from the last Team Summary upload.
      # Before any upload, sets/games come from entered line scores and points
      # stay blank — USTA weights points per position, so we can't count them.
      my_stats =
        if @team.usta_synced_at
          { matches_played: @team.usta_matches_played.to_i, points: @team.usta_points.to_i,
            sets_won: @team.usta_sets_won.to_i, sets_lost: @team.usta_sets_lost.to_i,
            games_won: @team.usta_games_won.to_i, games_lost: @team.usta_games_lost.to_i,
            games_won_pct: @team.usta_games_won_pct.to_f }
        else
          compute_team_standings_stats(@team)
        end
      @standings << my_stats.merge(name: @team.name, is_self: true)

      @division_teams.each do |dt|
        gw = dt.games_won.to_i
        gl = dt.games_lost.to_i
        # Prefer USTA's published % (it excludes defaults; ours can't).
        pct = dt.games_won_pct&.to_f ||
              ((gw + gl).positive? ? (gw.to_f / (gw + gl) * 100).round(2) : 0.0)
        @standings << {
          name: dt.name,
          is_self: false,
          matches_played: dt.matches_played.to_i,
          points: dt.points.to_i,
          sets_won: dt.sets_won.to_i,
          sets_lost: dt.sets_lost.to_i,
          games_won: gw,
          games_lost: gl,
          games_won_pct: pct
        }
      end

      # Sort: most points first, then matches played, then team name
      @standings.sort_by! { |s|
        [ -s[:points].to_i, -s[:matches_played].to_i, s[:name] ]
      }
    end

    # Player stats (visible to everyone on the Player Stats tab)
    @player_stats_data = build_player_analytics

    # Team chart data — always present (empty bars when no matches
    # have been played). Feeds the CSS bar charts on the Player
    # Stats tab.
    @team_charts = build_team_chart_stats

    # Captain analytics (only computed for captains)
    if @is_captain
      @player_analytics = @player_stats_data
      @doubles_pairings = build_doubles_pairings
    end

    # Load current user's availability for each match
    match_ids = (@upcoming_matches + @past_matches).map(&:id)
    @my_availabilities = Availability.where(user: current_user, match_id: match_ids).index_by(&:match_id)
  end

  # GET /find-team — search for existing teams to join
  def search
    @query = params[:q].to_s.strip
    if @query.present?
      @results = TennisTeam.where("name LIKE ? OR section LIKE ?", "%#{@query}%", "%#{@query}%")
                           .order(:name)
                           .limit(20)
    else
      @results = []
    end
  end

  # GET /create-team — form to create a new team
  def new
    # Any logged-in user can create a team. "Start from a previous team"
    # (Tara, Nov 23 2026): pick a team you captain and the form fills in from it.
    @replicable_teams = replicable_teams
    @source_team = @replicable_teams.detect { |t| t.id.to_s == params[:from].to_s } if params[:from].present?
  end

  # POST /create-team — create a new team
  def create
    team = current_user.tennis_teams.new(
      name: params[:name].to_s.strip,
      league_category: params[:league_category].presence || "USTA",
      team_type: params[:team_type].to_s.strip.presence,
      section: params[:section].to_s.strip.presence || "Middle States",
      gender: "F",
      season_name: params[:season_name].to_s.strip.presence
    )

    source = replicable_teams.detect { |t| t.id.to_s == params[:from_team_id].to_s } if params[:from_team_id].present?
    team.assign_attributes(source.attributes.slice(*REPLICATED_TEAM_FIELDS)) if source
    team.gender = source&.gender.presence || "F"
    # The League menu wins over a copied team's league (you may be moving leagues).
    if (league = TennisTeam.league_choice_attributes(params[:league_choice], params[:league_name]))
      team.assign_attributes(league)
      if league[:league_name].nil? && %w[local other].include?(params[:league_choice].to_s)
        team.errors.add(:base, "Type your league's name")
        @replicable_teams = replicable_teams
        @source_team = source
        flash.now[:alert] = "Please type your league's name."
        return render :new, status: :unprocessable_entity
      end
    end

    if team.save
      # Creator becomes captain
      TeamMembership.create!(user: current_user, tennis_team: team, role: "captain")
      copied = source && params[:copy_roster] == "1" ? copy_roster(source, team) : 0
      note = copied.positive? ? " #{copied} #{'player'.pluralize(copied)} copied from #{source.name}." : ""
      redirect_to team_path(team), notice: "#{team.name} created! You're the captain.#{note}"
    else
      flash.now[:alert] = team.errors.full_messages.join(", ")
      @replicable_teams = replicable_teams
      @source_team = source
      render :new, status: :unprocessable_entity
    end
  end

  # POST /teams/:team_id/add_player — captain adds a player by email.
  #
  # Matching order, to avoid creating duplicate users:
  #   1. Exact email match → reuse that User
  #   2. Same-name placeholder already on this team with blank or
  #      matching email and no password yet → attach the email to
  #      that placeholder
  #   3. Otherwise → create a brand-new User
  def add_player
    @team = TennisTeam.find(params[:team_id])
    unless @team.can_set_lineup?(current_user) || current_user.admin?
      return redirect_to team_path(@team), alert: "Only captains and co-captains can add players."
    end

    email = params[:email].to_s.downcase.strip
    name  = params[:player_name].to_s.strip

    if email.blank?
      return redirect_to team_path(@team), alert: "Please enter an email address."
    end

    player = User.find_by(email: email)

    if player.nil? && name.present?
      # Look for a placeholder teammate (seeded or added earlier by
      # the captain) with the same name, no password set, and an
      # empty email slot.
      placeholder = @team.members
                         .where(password_digest: nil)
                         .where("LOWER(name) = ?", name.downcase)
                         .where("email IS NULL OR email = ''")
                         .first
      if placeholder
        placeholder.update!(email: email)
        player = placeholder
      else
        player = User.create!(name: name, email: email, admin: false)
      end
    elsif player.nil?
      return redirect_to team_path(@team),
                         alert: "No account found for #{email}. Enter their name too so we can create one."
    end

    if @team.team_memberships.exists?(user: player)
      redirect_to team_path(@team), notice: "#{player.name} is already on the team."
    else
      TeamMembership.create!(user: player, tennis_team: @team, role: "player")
      redirect_to team_path(@team), notice: "#{player.name} has been added to #{@team.name}!"
    end
  end

  # POST /teams/:id/make_captain?user_id= — add another captain. Current
  # captains stay captains (a team can have several, e.g. Legacy 1).
  def make_captain
    @team = TennisTeam.find(params[:id])
    unless @team.can_set_lineup?(current_user) || current_user.admin?
      return redirect_to team_path(@team), alert: "Only a captain can add a captain."
    end

    membership = @team.team_memberships.active.find_by(user_id: params[:user_id])
    unless membership
      return redirect_to team_path(@team), alert: "That player isn't on the active roster."
    end

    if membership.captain?
      return redirect_to team_path(@team), notice: "#{membership.user.name} is already a captain."
    end

    membership.update!(role: "captain")
    redirect_to team_path(@team, tab: "roster"), notice: "#{membership.user.name} is now a captain of #{@team.name}."
  end

  # POST /teams/:id/paste_roster
  #
  # Accepts a big textarea of pasted roster text and creates placeholder
  # User rows + TeamMemberships for each name found. Robust to a bunch
  # of formats we've seen from USTA TennisLink / Del-Tri / Inter-Club:
  #
  #   Single column with rating:
  #     Jaclyn Groenen (4.0)
  #     Jaclyn Groenen 4.0
  #
  #   Single column with position number (not a rating):
  #     Demi Lin          27
  #     Tricia MacKay     28
  #
  #   Multi-column grid (copy-paste from a table on the site):
  #     Rachel Miller  3.5    Katharine Quigley  3      Demi Lin  3.5
  #     Rebecca Feinberg 3.5  Lisa Tan  3.5            Tricia MacKay  3.5
  #
  # Strategy: scan the entire pasted blob for "First Last" or "First
  # Middle Last" patterns (two-plus words starting with capitals),
  # ignoring ratings, position numbers, role columns, and header
  # garbage like "Team Roster" or "Player Name" via a stopword list.
  def paste_roster
    @team = TennisTeam.find(params[:team_id])
    unless @team.can_set_lineup?(current_user) || current_user.admin?
      return redirect_to team_path(@team),
                         alert: "Only captains and co-captains can paste a roster."
    end

    raw = params[:roster].to_s
    if raw.strip.empty?
      return redirect_to team_path(@team),
                         alert: "Paste some names into the box first."
    end

    names = extract_names_from_paste(raw)

    if names.empty?
      return redirect_to team_path(@team, tab: "captain"),
                         alert: "Couldn't find any player names in that paste. Make sure names use First Last format."
    end

    added   = []
    already = []

    names.each do |name|
      existing = @team.members.find { |u| u.name.to_s.downcase == name.downcase }
      if existing
        already << name
        next
      end

      reuse  = User.where("LOWER(name) = ?", name.downcase).first
      player = reuse || User.create!(name: name, admin: false)
      TeamMembership.create!(user: player, tennis_team: @team, role: "player")
      added << name
    end

    parts = []
    parts << "Added #{added.size}: #{added.join(', ')}" if added.any?
    parts << "Already on team: #{already.join(', ')}" if already.any?
    parts << "Nothing added" if parts.empty?

    redirect_to team_path(@team, tab: "captain"),
                notice: parts.join(" · ")
  end

  # POST /teams/:id/archive_season — captain archives the whole current
  # roster under a season label. All active memberships get moved to
  # archived_season=<season>; the roster view resets to empty and past
  # seasons become browsable under the Roster tab. Players can rejoin
  # (or be re-added) for the new season without duplicate-key conflicts
  # thanks to the partial unique index on active memberships.
  # POST /teams/:id/sync_scores — any teammate can pull this team's scores
  # from its league site now instead of waiting for the hourly sync.
  def sync_scores
    team = TennisTeam.find_by(id: params[:id])
    return redirect_to(teams_path, alert: "Team not found.") unless team
    return redirect_to(teams_path, alert: "You're not a member of that team.") unless member_of?(team) || current_user.admin?
    return redirect_to(team_path(team), alert: "This team's scores don't come from a league website.") if team.tenniscores_url.blank?

    if TeamSyncJob.running?(team.id)
      redirect_to team_path(team), notice: "Already syncing. Refresh in a minute to see new scores."
    else
      Rails.cache.write(TeamSyncJob.key(team.id), { state: "running", started_at: Time.current }, expires_in: 1.day)
      TeamSyncJob.perform_later(team.id)
      redirect_to team_path(team), notice: "Syncing scores from the league site. Refresh in a minute to see them."
    end
  end

  def archive_season
    @team = TennisTeam.find(params[:id])
    unless @team.can_set_lineup?(current_user) || current_user.admin?
      return redirect_to team_path(@team),
                         alert: "Only captains can archive a season."
    end

    season = params[:season].to_s.strip
    season = @team.season_name.to_s.strip if season.blank?
    if season.blank?
      return redirect_to team_path(@team, tab: "roster"),
                         alert: "Add a season label (e.g. 2025/2026) before archiving."
    end

    count = @team.team_memberships.active.count
    if count.zero?
      return redirect_to team_path(@team, tab: "roster"),
                         alert: "No active players to archive."
    end

    @team.team_memberships.active.update_all(
      archived_season: season,
      updated_at: Time.current
    )

    redirect_to team_path(@team, tab: "roster"),
                notice: "Archived #{count} player#{'s' unless count == 1} under #{season}."
  end

  # Captain advances the team along the playoff path (or clears it). Sets which
  # level the team is competing at, which drives the celebration banner and the
  # default stage for new matches.
  def advance
    @team = TennisTeam.find(params[:id])
    unless @team.can_set_lineup?(current_user) || current_user.admin?
      return redirect_to team_path(@team), alert: "Only captains can update the playoff status."
    end

    level = params[:playoff_level].to_s.strip
    level = nil unless TennisTeam::PLAYOFF_LEVELS.include?(level)
    @team.update(playoff_level: level)

    message = level ? "#{@team.name} is now competing in the #{level}!" : "Back to the regular season."
    redirect_to team_path(@team), notice: message
  end

  # Captain manually enters opponent standings (USTA doesn't publish these
  # publicly). Edits the DivisionTeam rows shown on the Standings tab.
  def edit_standings
    @team = TennisTeam.find(params[:id])
    unless @team.can_set_lineup?(current_user) || current_user.admin?
      return redirect_to team_path(@team), alert: "Only captains can edit standings."
    end
    @division_teams = @team.division_teams.order(:name)
  end

  def update_standings
    @team = TennisTeam.find(params[:id])
    unless @team.can_set_lineup?(current_user) || current_user.admin?
      return redirect_to team_path(@team), alert: "Only captains can edit standings."
    end

    (params[:division_teams] || {}).each do |id, attrs|
      dt = @team.division_teams.find_by(id: id)
      next unless dt
      dt.update(standings_attrs(attrs))
    end

    new_opp = params[:new_opponent]
    if new_opp.present? && new_opp[:name].to_s.strip.present?
      @team.division_teams.create(standings_attrs(new_opp).merge(name: new_opp[:name].strip))
    end

    redirect_to team_path(@team, anchor: "standings"), notice: "Opponent standings updated."
  end

  # POST /teams/:id/archive — move a whole team into Past Seasons. It stays a
  # full record (schedule, results, standings all viewable), just out of the
  # active My Teams list.
  def archive
    team = TennisTeam.find(params[:id])
    unless team.can_set_lineup?(current_user) || current_user.admin? || team.user_id == current_user.id
      return redirect_to team_path(team), alert: "Only captains can archive a team."
    end
    team.update_column(:archived, true)
    redirect_to teams_path, notice: "#{team.name} moved to Past Seasons. You can still open it any time."
  end

  # DELETE /teams/:id — remove a team added by mistake (or set up wrong).
  # Only an admin or whoever added the team, and only while no scores are
  # entered: a team with results is history, so it's archived instead.
  def destroy
    team = TennisTeam.find(params[:id])
    unless current_user.admin? || team.user_id == current_user.id
      return redirect_to team_path(team), alert: "Only the person who added this team can delete it."
    end
    if team.matches.completed.exists?
      return redirect_to team_path(team), alert: "#{team.name} has scores entered, so it can't be deleted. Use Archive team instead."
    end

    TennisTeam.transaction do
      Notification.where(tennis_team_id: team.id).delete_all
      team.destroy!
    end
    redirect_to teams_path, notice: "#{team.name} was deleted."
  end

  # POST /teams/:id/unarchive — bring a team back to the active list.
  def unarchive
    team = TennisTeam.find(params[:id])
    unless team.can_set_lineup?(current_user) || current_user.admin? || team.user_id == current_user.id
      return redirect_to team_path(team), alert: "Only captains can restore a team."
    end
    team.update_column(:archived, false)
    redirect_to team_path(team), notice: "#{team.name} is active again."
  end

  def edit_info
    @team = TennisTeam.find(params[:id])
    unless @team.can_set_lineup?(current_user) || current_user.admin?
      return redirect_to team_path(@team), alert: "Only captains can edit team info."
    end
    @captain = @team.captain
  end

  def update_info
    @team = TennisTeam.find(params[:id])
    unless @team.can_set_lineup?(current_user) || current_user.admin?
      return redirect_to team_path(@team), alert: "Only captains can edit team info."
    end

    unless @team.update(team_info_params)
      return redirect_to edit_info_team_path(@team), alert: @team.errors.full_messages.to_sentence
    end

    captain = @team.captain
    if captain && params[:captain_phone]
      captain.update(phone: params[:captain_phone].to_s.strip.presence)
    end

    redirect_to team_path(@team, anchor: "standings"), notice: "Team info updated."
  end

  private

  # Team details a "Start from a previous team" copy carries over. Never the
  # schedule, scores, league-site links or USTA standings: those belong to the
  # old season.
  REPLICATED_TEAM_FIELDS = %w[league_category league_name team_type section district flight rating
                              home_court home_court_address line_format standings_style team_colors].freeze

  # Teams you can start a new season from: ones you captain or co-captain,
  # current or past (an archived spot still counts).
  def replicable_teams
    TennisTeam.joins(:team_memberships)
              .where(team_memberships: { user_id: current_user.id, role: %w[captain co_captain] })
              .distinct.order(start_date: :desc, created_at: :desc).to_a
  end

  # Copies the old team's current players (captains and co-captains keep their
  # role). The old team is never changed. Returns how many were added.
  def copy_roster(source, team)
    added = 0
    source.team_memberships.where(archived_season: nil).where.not(user_id: current_user.id).find_each do |m|
      next if team.team_memberships.where(user_id: m.user_id, archived_season: nil).exists?
      team.team_memberships.create!(user_id: m.user_id, role: m.role)
      added += 1
    end
    added
  end


  # When an item on the Coming Up list happens (team events have a date only).
  def coming_up_time(item)
    case item
    when Match    then item.match_date
    when Friendly then item.starts_at
    else item.event_date.in_time_zone
    end
  end

  def team_info_params
    params.require(:tennis_team).permit(
      :section, :district, :team_type, :flight, :rating, :gender,
      :home_court, :home_court_address, :season_name, :start_date, :team_colors,
      :stats_sheet_url
    )
  end

  def standings_attrs(attrs)
    {
      matches_played: attrs[:matches_played].to_i,
      points: attrs[:points].to_i,
      sets_won: attrs[:sets_won].to_i,
      sets_lost: attrs[:sets_lost].to_i,
      games_won: attrs[:games_won].to_i,
      games_lost: attrs[:games_lost].to_i
    }
  end

  # Pull "First Last" / "First Middle Last" patterns out of pasted
  # roster text. Works on multi-column grids as well as single-column
  # lists by scanning the entire blob with one regex. Filters out
  # obvious header garbage ("Team Roster", "Player Name", "Captain Name")
  # via a stopword list so we don't create bogus placeholder rows.
  # Match "First Last" or "First Middle Last" where the words are
  # separated by horizontal whitespace ONLY — spaces and tabs, not
  # newlines. Using `\s` here would chain names across lines, e.g.
  # "Team Roster\nJane Doe" would be parsed as a single 4-word match.
  NAME_REGEX = /[A-Z][a-zA-Z'\-]*(?:[ \t]+[A-Z][a-zA-Z'\-]*)+/

  HEADER_STOPWORDS = %w[
    team roster player players captain co-captain name names rating
    ratings section division level division member members list schedule
    match matches opponent opponents coach home away
  ].freeze

  def extract_names_from_paste(raw)
    # Normalize horizontal Unicode whitespace to regular spaces. Web
    # tables (TennisLink especially) copy with non-breaking spaces
    # (U+00A0) between first and last names. Those look identical to
    # regular spaces but don't match the `[ \t]+` in NAME_REGEX, so
    # without this pass the parser returns 0 matches on a real paste.
    raw = raw.to_s.gsub(/[\u00A0\u2000-\u200A\u202F\u205F\u3000]/, " ")
    matches = raw.scan(NAME_REGEX).map(&:strip).reject(&:blank?)

    seen = {}
    result = []
    matches.each do |m|
      # Filter out things where every word is a known header/label.
      words = m.downcase.split(/\s+/)
      next if words.all? { |w| HEADER_STOPWORDS.include?(w) }

      # Also filter out matches that are purely one word after stopword
      # removal (defensive against something like "Roster Smith").
      non_stop = words.reject { |w| HEADER_STOPWORDS.include?(w) }
      next if non_stop.size < 2 && !non_stop.empty? && non_stop != words

      key = m.downcase
      next if seen[key]
      seen[key] = true
      result << m
    end
    result
  end

  def require_login
    redirect_to login_path, alert: "Please sign in first." unless current_user
  end

  def member_of?(team)
    team.team_memberships.exists?(user: current_user) || team.user_id == current_user.id
  end

  # Seasons shown in the team page's season switch: the linked seasons this
  # person can open. Empty when the team has only one season.
  def season_switch_teams(team)
    teams = team.season_teams
    return [] if teams.size < 2
    visible = teams.select { |t| t == team || member_of?(t) || current_user.admin? }
    visible.size < 2 ? [] : visible
  end

  # Compute TennisLink-style standings stats for a team from its
  # entered match results. Returns a hash with matches_played, points,
  # sets_won, sets_lost, games_won, games_lost, games_won_pct.
  #
  # Scores are assumed to be entered from OUR team's perspective:
  # "6-3" means our team won 6 games, opponent won 3 in that set.
  # All stats default to 0 if no results have been entered yet.
  def compute_team_standings_stats(team)
    completed = team.matches.completed.includes(:match_lines)

    stats = {
      matches_played: completed.count,
      # Unknown until a USTA Team Summary is uploaded — USTA weights points
      # per position (e.g. a 4-line match can be worth 23), so we don't guess.
      points:         nil,
      sets_won:       0,
      sets_lost:      0,
      games_won:      0,
      games_lost:     0,
      games_won_pct:  0.0
    }

    completed.each do |match|
      match.match_lines.each do |line|
        [ line.set1_score, line.set2_score, line.set3_score ].each do |score|
          next if score.blank?

          # Strip tiebreak notation like "7-6(5)" → "7-6"
          cleaned = score.to_s.gsub(/\(.*?\)/, "").strip
          parts = cleaned.split(/[-–]/).map { |n| n.to_s.strip.to_i }
          next unless parts.size == 2

          our_games, their_games = parts
          stats[:games_won]  += our_games
          stats[:games_lost] += their_games
          if our_games > their_games
            stats[:sets_won] += 1
          else
            stats[:sets_lost] += 1
          end
        end
      end
    end

    total_games = stats[:games_won] + stats[:games_lost]
    if total_games > 0
      stats[:games_won_pct] = (stats[:games_won].to_f / total_games * 100).round(2)
    end

    stats
  end

  # Aggregate team-level chart data for the Player Stats tab.
  # Returns a hash that's safe to pass to the view whether or not
  # any matches have been played yet — empty structures render as
  # grey "0" bars.
  def build_team_chart_stats
    completed_matches = @team.matches.completed.includes(match_lines: { match_line_players: :user })

    charts = {
      overall:          { wins: 0, losses: 0, ties: 0, total: 0, pct: 0 },
      singles_doubles:  { singles_total: 0, singles_wins: 0, singles_pct: 0,
                          doubles_total: 0, doubles_wins: 0, doubles_pct: 0 },
      by_line:          {},     # "1S" => { wins:, total:, pct: }, ...
      matches_played:   [],     # [{ name:, count: }, ...] sorted desc
      partnerships:     [],     # [{ names:, wins:, total:, pct: }, ...] sorted desc
      recent_matches:   [],     # [{ date:, opponent:, result:, score: }]
      is_empty:         completed_matches.empty?
    }

    # Seed by_line with zeros for whichever lines this team's league
    # uses so the chart always has the right number of bars to draw:
    #   USTA:       1S, 1D, 2D, 3D, 4D    (5 bars)
    #   Inter-Club: 1D, 2D, 3D, 4D, 5D, 6D (6 bars)
    #   Del-Tri:    1D, 2D, 3D, 4D, 5D, 6D (6 bars)
    @team.lineup_slot_plan.keys.map { |lt, pos|
      lt == "singles" ? "#{pos}S" : "#{pos}D"
    }.uniq.each do |label|
      charts[:by_line][label] = { wins: 0, total: 0, pct: 0 }
    end

    # Team overall record (per match, not per line)
    charts[:overall][:wins]   = completed_matches.where(result: "win").count
    charts[:overall][:losses] = completed_matches.where(result: "loss").count
    # Ties count as ties (a tie = half a win in win %), the same as the header.
    charts[:overall][:ties]   = completed_matches.where(result: "tie").count
    charts[:overall][:total]  = charts[:overall][:wins] + charts[:overall][:losses] + charts[:overall][:ties]
    if charts[:overall][:total] > 0
      charts[:overall][:pct] = ((charts[:overall][:wins] + charts[:overall][:ties] / 2.0) / charts[:overall][:total] * 100).round(0)
    end

    return charts if completed_matches.empty?

    # Line-level aggregates
    player_counts = Hash.new(0)
    partner_data  = Hash.new { |h, k| h[k] = { wins: 0, losses: 0, total: 0, names: k } }

    completed_matches.each do |match|
      match.match_lines.each do |line|
        next unless line.result.present?

        # Singles vs doubles totals
        if line.line_type == "singles"
          charts[:singles_doubles][:singles_total] += 1
          charts[:singles_doubles][:singles_wins]  += 1 if line.won?
        else
          charts[:singles_doubles][:doubles_total] += 1
          charts[:singles_doubles][:doubles_wins]  += 1 if line.won?
        end

        # Win % by line position
        line_label = line.line_type == "singles" ? "#{line.position}S" : "#{line.position}D"
        charts[:by_line][line_label] ||= { wins: 0, total: 0, pct: 0 }
        charts[:by_line][line_label][:total] += 1
        charts[:by_line][line_label][:wins]  += 1 if line.won?

        # Matches-played-per-player count
        line.match_line_players.each do |mlp|
          player_counts[[ mlp.user_id, mlp.user.name ]] += 1
        end

        # Doubles partnerships
        if line.line_type == "doubles"
          users = line.match_line_players.map(&:user).sort_by(&:name)
          next if users.size < 2
          key = users.map(&:name).join(" & ")
          partner_data[key][:total]  += 1
          partner_data[key][:wins]   += 1 if line.won?
          partner_data[key][:losses] += 1 if line.lost?
        end
      end
    end

    # Finalize singles/doubles percentages
    sd = charts[:singles_doubles]
    sd[:singles_pct] = sd[:singles_total] > 0 ? (sd[:singles_wins].to_f / sd[:singles_total] * 100).round(0) : 0
    sd[:doubles_pct] = sd[:doubles_total] > 0 ? (sd[:doubles_wins].to_f / sd[:doubles_total] * 100).round(0) : 0

    # Finalize by-line percentages
    charts[:by_line].each do |_label, data|
      data[:pct] = data[:total] > 0 ? (data[:wins].to_f / data[:total] * 100).round(0) : 0
    end

    # Matches played per player (sorted by count desc)
    charts[:matches_played] = player_counts.map { |(_uid, name), count|
      { name: name, count: count }
    }.sort_by { |p| [ -p[:count], p[:name] ] }

    # Top partnerships (sorted by win% desc, then total desc)
    charts[:partnerships] = partner_data.values.map { |d|
      pct = d[:total] > 0 ? (d[:wins].to_f / d[:total] * 100).round(0) : 0
      d.merge(pct: pct)
    }.sort_by { |p| [ -p[:pct], -p[:total] ] }

    # Recent matches (last 5 played, newest first)
    charts[:recent_matches] = completed_matches.sort_by(&:match_date).last(5).reverse.map { |m|
      {
        date:     m.match_date,
        opponent: m.opponent,
        result:   m.result,
        score:    m.score_summary
      }
    }

    charts
  end

  def build_player_analytics
    completed_matches = @team.matches.completed.includes(match_lines: { match_line_players: :user })
    return [] if completed_matches.empty?

    player_data = {}

    completed_matches.each do |match|
      match.match_lines.each do |line|
        line.match_line_players.each do |mlp|
          pd = player_data[mlp.user_id] ||= {
            user: mlp.user,
            name: mlp.user.name,
            matches_played: Set.new,
            singles: 0, doubles: 0,
            line_counts: Hash.new(0),
            wins: 0, losses: 0
          }
          pd[:matches_played].add(match.id)
          if line.line_type == "singles"
            pd[:singles] += 1
          else
            pd[:doubles] += 1
          end
          pd[:line_counts][line.line_label] += 1
          pd[:wins] += 1 if line.won?
          pd[:losses] += 1 if line.lost?
        end
      end
    end

    player_data.values.map do |pd|
      total_lines = pd[:singles] + pd[:doubles]
      total_results = pd[:wins] + pd[:losses]
      most_common = pd[:line_counts].max_by { |_, v| v }&.first

      {
        name: pd[:name],
        user_id: pd[:user]&.id,
        rating: (User::SHOW_COURT_REPORT_RATING ? pd[:user]&.court_report_rating : pd[:user]&.ntrp_rating),
        matches_played: pd[:matches_played].size,
        singles_pct: total_lines > 0 ? (pd[:singles].to_f / total_lines * 100).round(0) : 0,
        doubles_pct: total_lines > 0 ? (pd[:doubles].to_f / total_lines * 100).round(0) : 0,
        most_common_line: most_common,
        wins: pd[:wins],
        losses: pd[:losses],
        win_pct: total_results > 0 ? (pd[:wins].to_f / total_results * 100).round(0) : 0
      }
    end.sort_by { |p| -p[:matches_played] }
  end

  def build_doubles_pairings
    completed_matches = @team.matches.completed.includes(match_lines: { match_line_players: :user })
    return [] if completed_matches.empty?

    pairings = Hash.new { |h, k| h[k] = { wins: 0, losses: 0, played: 0 } }

    completed_matches.each do |match|
      match.match_lines.where(line_type: "doubles").each do |line|
        players = line.match_line_players.includes(:user).map(&:user).sort_by(&:name)
        next if players.size < 2
        key = players.map(&:name).join(" & ")
        pairings[key][:played] += 1
        pairings[key][:wins] += 1 if line.won?
        pairings[key][:losses] += 1 if line.lost?
      end
    end

    pairings.map do |names, data|
      total = data[:wins] + data[:losses]
      {
        names: names,
        played: data[:played],
        wins: data[:wins],
        losses: data[:losses],
        win_pct: total > 0 ? (data[:wins].to_f / total * 100).round(0) : 0
      }
    end.sort_by { |p| [ -p[:played], -p[:win_pct] ] }
  end

  # The hero's "Matches" and its breakdown, from the same items as the
  # schedule list: league matches, plus calendar entries a captain added as
  # a match (any kind except Friendly / Clinic, e.g. "Match", "Tournament").
  # Friendlies and clinics are listed and named in the breakdown but aren't
  # matches. Parts add up: played + need scores + to play (+ playoff).
  def schedule_counts(team, upcoming_events)
    now = Time.current
    regular, playoff = team.matches.partition { |m| !m.playoff? }
    match_events, other_events = upcoming_events.partition { |e| e.display_kind == "other" }
    played   = regular.count { |m| m.match_date < now && m.played? }
    awaiting = regular.count { |m| m.match_date < now && !m.played? }
    to_play  = regular.count { |m| m.match_date >= now } + match_events.size
    { played: played, awaiting: awaiting, to_play: to_play, playoff: playoff.size,
      total: regular.size + playoff.size + match_events.size,
      friendlies: other_events.count { |e| e.display_kind == "friendly" },
      clinics: other_events.count { |e| e.display_kind == "clinic" },
      next_date: [ team.next_match&.match_date&.to_date, match_events.map(&:event_date).min ].compact.min,
      started: team.matches.any? { |m| m.match_date < now } }
  end

  # [[name, times], ...] — the people you shared a friendly with, most first.
  def friendly_partner_counts(friendlies)
    counts = Hash.new(0)
    names = {}
    me = current_user.name.to_s.squish.downcase
    friendlies.each do |f|
      f.active_spots.each do |spot|
        next if spot.user_id == current_user.id || spot.name.to_s.squish.downcase == me
        key = spot.user_id ? "u#{spot.user_id}" : spot.name.to_s.squish.downcase
        names[key] ||= spot.name.to_s.squish
        counts[key] += 1
      end
    end
    counts.sort_by { |k, n| [ -n, names[k].downcase ] }.first(6).map { |k, n| [ names[k], n ] }
  end
end
