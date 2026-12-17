class ProfilesController < ApplicationController
  # Fewest matches before a win % or a "best" pick is shown (Tara, Nov 16 2026).
  MIN_SAMPLE = 3
  before_action :require_login

  # GET /profile — your own profile
  def show
    @user  = current_user
    @teams = current_user.member_teams.includes(:team_memberships).order(start_date: :desc)
    @teams = current_user.tennis_teams.order(start_date: :desc) if @teams.empty?
    @is_self = true
    @shared_teams = []
    split_teams(@user, @teams)
    @league_groups = PlayerRecord.league_groups(@user)
    load_record(@user)
    render :player
  end

  # POST /profile/deltri — save your Del-Tri player link and pull your history.
  def connect_deltri
    url = params[:deltri_player_url].to_s.strip
    current_user.update(deltri_player_url: url.presence)

    if url.blank?
      redirect_to settings_path, notice: "Removed your league link."
      return
    end

    result = DeltriPlayerImport.new(current_user).call
    if result.imported.any?
      redirect_to settings_path, notice: "Pulled your league matches — #{result}"
    else
      redirect_to settings_path, alert: "Couldn't read that league link. #{result.notes.join('; ')}"
    end
  end

  # POST /profile/deltri/refresh — pull your league-site matches again from
  # the link saved in Settings (the link itself never shows on the profile).
  def refresh_deltri
    unless current_user.deltri_player_url.present?
      return redirect_to settings_path, alert: "Add your league player-page link first."
    end

    result = DeltriPlayerImport.new(current_user).call
    if result.imported.any?
      redirect_to profile_path(anchor: "league-history"), notice: "Refreshed your league matches."
    else
      redirect_to profile_path(anchor: "league-history"), alert: "Couldn't refresh right now. #{result.notes.join('; ')}"
    end
  end

  # GET /profile/usta-results — how to download your USTA file, and the upload box.
  def usta_results
    @user = current_user
    @usta_count = current_user.player_matches.where(source: UstaPlayerResultsImport::SOURCE).count
    @usta_last = current_user.player_matches.where(source: UstaPlayerResultsImport::SOURCE).maximum(:updated_at)
  end

  USTA_MAX_BYTES = 2.megabytes

  # POST /profile/usta-results — save the matches in your TennisLink
  # "Individual Player Record" file to your own profile. Safe to repeat.
  def upload_usta_results
    file = params[:file]
    return redirect_to(profile_usta_results_path, alert: "Choose your USTA file first.") if file.blank?
    return redirect_to(profile_usta_results_path, alert: "That file is too big to be a USTA download.") if file.size > USTA_MAX_BYTES

    html = file.read.to_s.force_encoding("UTF-8").scrub
    outcome = UstaPlayerResultsImport.call(current_user, html)
    case outcome.status
    when :ok
      note = if outcome.added.zero? && outcome.updated.zero?
        "Your USTA matches are already up to date (#{outcome.total} in that file)."
      else
        "Saved your USTA results: #{outcome.added} new, #{outcome.updated} updated."
      end
      if outcome.lines_filled.to_i.positive?
        note += " #{outcome.lines_filled} #{outcome.lines_filled == 1 ? 'line was' : 'lines were'} also added to your team's matches, so your team page stats count them."
      end
      redirect_to profile_path(anchor: "league-history"), notice: note
    when :wrong_player
      redirect_to profile_usta_results_path,
                  alert: "That file is #{outcome.file_name.presence || 'someone else'}'s record, not yours. Each player uploads their own file from their own USTA account."
    else
      redirect_to profile_usta_results_path,
                  alert: "No matches found in that file. It needs to be your Individual Player Record, downloaded with \"Send To Excel\" (see the steps below)."
    end
  rescue StandardError => e
    Rails.logger.warn("USTA results upload failed: #{e.class}: #{e.message}")
    redirect_to profile_usta_results_path, alert: "Couldn't read that file. Make sure it's the Send To Excel download from your Individual Player Record."
  end

  # GET /settings — your private links and your synced calendar.
  def settings
    @user = current_user
    @external_events = @user.external_events.upcoming.limit(30)
  end

  # POST /profile/city — optional: the city shown next to your name.
  # Blank removes it. Only ever your own (current_user).
  def update_city
    city = params[:city].to_s.squish.first(60)
    current_user.update(location: city.presence)
    redirect_to profile_path, notice: city.present? ? "Saved your city." : "Removed your city."
  end

  # POST /profile/calendar — save your Google Calendar iCal link and pull the
  # tennis events (matches, clinics, friendlies) from it. Blank removes it.
  def connect_calendar
    url = params[:ical_url].to_s.strip
    current_user.update(ical_url: url.presence)

    if url.blank?
      current_user.external_events.delete_all
      redirect_to settings_path, notice: "Removed your Google Calendar link."
      return
    end

    result = GoogleCalendarImport.new(current_user).call
    if result.error
      redirect_to settings_path, alert: "Couldn't read that calendar link (#{result.error}). Make sure it's the secret iCal address from Google Calendar settings."
    else
      redirect_to settings_path, notice: "Synced #{result.imported} event#{'s' unless result.imported == 1} from your calendar (#{result.tennis} tennis)."
    end
  end

  # GET /players/:id — teammate's profile
  def player
    @user = User.find_by(id: params[:id])
    unless @user
      # A merged-away record: forward to the person it was merged into.
      kept = User.find_by(id: MergedUser.current_id_for(params[:id]))
      return redirect_to(player_path(kept, team: params[:team].presence), status: :moved_permanently) if kept

      redirect_to teams_path, alert: "Player not found."
      return
    end

    @teams = @user.member_teams.includes(:team_memberships).order(start_date: :desc)
    @is_self = (@user.id == current_user.id)
    split_teams(@user, @teams)

    # Optional team filter: the "Stats for …" dropdown scopes the match-line
    # stats to one of this player's teams so you can flip between them without
    # leaving the page. Nil = "All Teams" (the default combined view).
    @selected_team = @teams.detect { |t| t.id.to_s == params[:team].to_s } if params[:team].present?
    # Or one league (Tara, Dec 13 2026: "split my page details by league").
    @league_groups = PlayerRecord.league_groups(@user)
    @selected_league = @league_groups.detect { |g| g == params[:league].to_s } unless @selected_team

    # Find teams you share with this player
    my_team_ids = current_user.member_teams.pluck(:id)
    their_team_ids = @user.member_teams.pluck(:id)
    shared_ids = my_team_ids & their_team_ids
    @shared_teams = TennisTeam.where(id: shared_ids).order(start_date: :desc)
    load_record(@user, team: @selected_team, league: @selected_league)
  end

  private

  def require_login
    redirect_to login_path unless current_user
  end

  # Current teams first, past seasons separately (see User#current_and_past_teams).
  def split_teams(user, teams)
    @current_teams, @past_teams = user.current_and_past_teams(teams)
  end

  def load_record(user, team: nil, league: nil)
    @record = PlayerRecord.new(user, team: team, league: league)
    @playing_stats = build_playing_stats(@record)
    @partner_records = PartnerRecords.new(@record)
    @quick_facts = build_quick_facts(@record, team: team)
    @league_year_stats = @record.by_league_year
    @year_stats = @record.by_year
    @deltri_matches = user.player_matches.chronological.group_by { |pm| [ pm.league, pm.division ] }
    @counted_elsewhere_ids = @record.duplicate_player_match_ids
  end

  # Every stat on the profile comes from one PlayerRecord (see
  # app/services/player_record.rb), so the numbers always agree.
  def build_record(user, team: nil)
    PlayerRecord.new(user, team: team)
  end

  def build_playing_stats(record)
    entries = record.entries
    user = record.user

    # Always return a well-formed hash so the view can show the stat
    # structure even before any matches have been played. Empty sections
    # (partners, recent matches) degrade gracefully in the view.
    stats = {
      overall:        { won: 0, lost: 0, total: 0, pct: 0 },
      singles:        { won: 0, total: 0, pct: 0 },
      doubles:        { won: 0, total: 0, pct: 0 },
      by_line:        {},
      by_team:        [],  # [{ name:, won:, total:, pct: }]
      partners:       [],
      best_partner:   nil,
      recent:         [],
      usual_doubles_line:    nil,  # e.g. "2D" — the line this player plays most often
      matches_played_by_team: [],  # [{ team_name:, count: }]
      matches_played_total:   0,
      from_league_sites:      record.league_site_entries.size,
      is_empty:       entries.empty?
    }

    return stats if entries.empty?

    overall = PlayerRecord.tally(entries)
    stats[:overall] = overall.merge(pct: pct(overall[:won], overall[:total]))

    singles, doubles = entries.partition(&:singles)
    stats[:singles] = { won: singles.count(&:won?), total: singles.size, pct: pct(singles.count(&:won?), singles.size) }
    stats[:doubles] = { won: doubles.count(&:won?), total: doubles.size, pct: pct(doubles.count(&:won?), doubles.size) }

    # Win % by line position (only rows that say which line)
    entries.select(&:line_label).group_by(&:line_label).each do |label, group|
      w = group.count(&:won?)
      stats[:by_line][label] = { won: w, total: group.size, pct: pct(w, group.size) }
    end

    # Usual doubles line — the doubles position this player plays most often.
    top = doubles.filter_map(&:position).tally.max_by { |_, count| count }
    stats[:usual_doubles_line] = "#{top.first}D" if top

    # Matches per team — same definition as everywhere else (one per line).
    team_counts = entries.group_by { |e| e.team_name.presence || e.league }.transform_values(&:size)
    stats[:matches_played_by_team] = team_counts.map { |name, count| { team_name: name, count: count } }
                                                .sort_by { |t| -t[:count] }
    stats[:matches_played_total] = entries.size

    # Win % by team (same one-line-per-match definition), most matches first.
    stats[:by_team] = entries.group_by { |e| e.team_name.presence || e.league }.map do |name, group|
      w = group.count(&:won?)
      { name: name, won: w, total: group.size, pct: pct(w, group.size) }
    end.sort_by { |t| [ -t[:total], t[:name].to_s ] }

    # Doubles partner stats
    # Grouped by person, not by spelling: league websites type partner names
    # as text ("Joanne Steinberg"), so they're matched to the Court Report
    # player ("JoAnne Steinberg") ignoring case, spacing and accents, and
    # shown with the Court Report spelling.
    partner_data = Hash.new { |h, k| h[k] = { won: 0, lost: 0, total: 0 } }
    display_name = {}
    doubles.sort_by { |e| e.source == :court_report ? 0 : 1 }.each do |e|
      e.partners.each do |name|
        key = name.to_s.unicode_normalize(:nfkd).gsub(/\p{Mn}/, "").downcase.squish
        display_name[key] ||= name
        partner_data[key][:total] += 1
        partner_data[key][:won] += 1 if e.won?
        partner_data[key][:lost] += 1 if e.lost?
      end
    end
    # Percentages and "best" need a real sample: under MIN_SAMPLE matches a
    # partner shows a record but no %, and can't be Best Partner (a 1-0
    # partnership isn't "best"). Qualified partners first, best % first.
    rows = partner_data.map do |key, data|
      { name: display_name[key], won: data[:won], lost: data[:lost], total: data[:total], pct: pct(data[:won], data[:total]),
        qualified: data[:total] >= MIN_SAMPLE }
    end
    qualified, small = rows.partition { |p| p[:qualified] }
    stats[:partners] = qualified.sort_by { |p| [ -p[:pct], -p[:total], p[:name].to_s ] } +
                       small.sort_by { |p| [ -p[:total], -p[:won], p[:name].to_s ] }
    stats[:best_partner] = qualified.any? ? stats[:partners].first : nil

    # Recent matches (last 5)
    stats[:recent] = entries.last(5).reverse.map do |e|
      {
        date: e.date, opponent: e.opponent,
        team: e.team_name, line_label: e.line_label, result: e.result, score: e.score,
        players: e.player_ids, opponents: e.opponents, from_league_site: e.source == :league_site
      }
    end

    # Resolve opponent names to Court Report players so they can link to that
    # player's stats. Names we don't have a profile for stay as plain text.
    all_names = stats[:recent].flat_map { |m| split_opponent_names(m[:opponents]) }.uniq
    id_by_name = {}
    if all_names.any?
      User.where("LOWER(name) IN (?)", all_names.map(&:downcase))
          .each { |u| id_by_name[u.name.downcase] = u.id }
    end
    stats[:recent].each do |m|
      m[:opponent_players] = split_opponent_names(m[:opponents]).map do |name|
        { name: name, id: id_by_name[name.downcase] }
      end
    end

    stats
  end

  # Lineup Quick Facts follow the SEASON, not the whole career, and are split
  # by league (Tara, Dec 13 2026: "I usually play line 1D or singles… it
  # depends on the league", "I play with different players for different
  # leagues"). One row per league; USTA one row per team.
  # This season = lines on the player's CURRENT teams (the same split as the
  # profile's Teams / Past seasons), plus league-website rows (subbing) dated
  # on or after the earliest current team's start. With one team picked in
  # "Stats for", that team's lines (any season).
  def build_quick_facts(record, team: nil)
    entries = team ? record.entries : this_season(record)
    groups = entries.group_by do |e|
      league = e.league_group.presence || e.league
      league == "USTA" ? [ league, e.team_name ] : [ league, nil ]
    end
    rows = groups.map do |(league, team_name), group|
      teams = team_name ? [ team_name ] : group.map(&:team_name).compact.uniq
      quick_fact_row(league, teams, group)
    end
    { this_season: team.nil?, total: entries.size,
      rows: rows.sort_by { |r| [ -r[:total], r[:league].to_s, r[:teams].join ] } }
  end

  def this_season(record)
    current_ids = Array(@current_teams).map(&:id)
    starts = Array(@current_teams).filter_map(&:start_date)
    starts += record.entries.select { |e| current_ids.include?(e.team_id) }.filter_map(&:date)
    season_start = starts.min
    record.entries.select do |e|
      if e.source == :court_report
        current_ids.include?(e.team_id)
      else
        season_start && e.date && e.date >= season_start
      end
    end
  end

  def quick_fact_row(league, teams, entries)
    labelled = entries.select(&:line_label)
    counts = labelled.map(&:line_label).tally
    # Most played; a tie goes to the line played most recently.
    usual = counts.max_by { |label, n| [ n, labelled.rindex { |e| e.line_label == label } ] }&.first

    partners = Hash.new { |h, k| h[k] = { won: 0, total: 0 } }
    display = {}
    entries.reject(&:singles).each do |e|
      e.partners.each do |name|
        key = name.to_s.unicode_normalize(:nfkd).gsub(/\p{Mn}/, "").downcase.squish
        display[key] ||= name
        partners[key][:total] += 1
        partners[key][:won] += 1 if e.won?
      end
    end
    best = partners.select { |_, d| d[:total] >= MIN_SAMPLE }
                   .map { |k, d| { name: display[k], won: d[:won], total: d[:total], pct: pct(d[:won], d[:total]) } }
                   .min_by { |p| [ -p[:pct], -p[:total], p[:name].to_s ] }
    # Under 3 together: show who she plays with most, without a %.
    most = partners.max_by { |k, d| [ d[:total], display[k].to_s ] }
    t = PlayerRecord.tally(entries)

    { league: league, teams: teams, total: entries.size, won: t[:won], lost: t[:lost],
      usual_line: usual, usual_count: usual ? counts[usual] : 0, lined: labelled.size,
      singles: entries.count(&:singles), best_partner: best,
      most_partner: (best.nil? && most) ? { name: display[most.first], total: most.last[:total] } : nil }
  end

  # Splits a free-text opponents string ("Jane Smith / Mary Jones") into
  # individual names, dropping blanks and obvious placeholders ("N/A",
  # "Default", "TBD") that early seed rows carried.
  def split_opponent_names(str)
    str.to_s.split(%r{[/,]}).map(&:strip).reject do |n|
      n.blank? || n.match?(/\A(n\/?a|default|tbd|—|-)\z/i) || n.downcase.include?("default")
    end
  end

  def pct(won, total)
    return 0 if total == 0
    (won.to_f / total * 100).round(0)
  end
end
