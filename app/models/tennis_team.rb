class TennisTeam < ApplicationRecord
  belongs_to :user
  has_many :team_memberships, dependent: :destroy
  has_many :team_subs, dependent: :destroy
  has_many :members, through: :team_memberships, source: :user
  has_many :matches, dependent: :destroy
  has_many :team_events, dependent: :destroy
  has_many :division_teams, dependent: :destroy
  has_many :join_requests, dependent: :destroy

  # Seasons (Tara, Dec 8 2026): each season of a team is its own team record
  # ("Kiss My Ace" Spring 2026 → "Kiss My Ace Winter" Winter 2026-27).
  # next_season_team links one season to the next, so the team page can open
  # on the newest season and offer a switch back to older ones.
  belongs_to :next_season_team, class_name: "TennisTeam", optional: true
  has_one :previous_season_team, class_name: "TennisTeam", foreign_key: :next_season_team_id,
          inverse_of: :next_season_team, dependent: :nullify

  # Only a Google Sheets link may be saved as the team's stats sheet.
  validates :stats_sheet_url, format: { with: %r{\Ahttps://docs\.google\.com/spreadsheets/}i,
                                        message: "must be a Google Sheets link (https://docs.google.com/spreadsheets/...)" },
                              allow_blank: true
  normalizes :stats_sheet_url, with: ->(url) { url.strip.presence }

  LEAGUE_CATEGORIES = %w[USTA Inter-Club Local].freeze

  # The USTA playoff path a team can advance through after winning its flight.
  PLAYOFF_LEVELS = %w[Districts Sectionals Nationals].freeze

  validates :league_category, inclusion: { in: LEAGUE_CATEGORIES }

  # The League menu on Create a Team (Tara, Nov 23 2026): her leagues by name,
  # plus other areas' leagues (Atlanta, NorCal, Houston, Chicago) and "Other",
  # so a player anywhere can set up a team. Each choice stores the category,
  # league name and standings layout the rest of the app already reads
  # (league_group, line_rule, standings_layout).
  LEAGUE_CHOICES = [
    { key: "usta",     group: "National",          label: "USTA",                                 category: "USTA",       name: nil },
    { key: "deltri",   group: "Philadelphia area", label: "Del-Tri",                              category: "Local",      name: "Del-Tri" },
    { key: "buxmont",  group: "Philadelphia area", label: "Bux-Mont",                             category: "Local",      name: "Bux-Mont", style: "win_loss" },
    { key: "cup",      group: "Philadelphia area", label: "Inter-Club (Cup)",                     category: "Inter-Club", name: "Inter-Club" },
    { key: "alta",     group: "Other areas",       label: "ALTA (Atlanta)",                       category: "Local",      name: "ALTA", style: "win_loss" },
    { key: "norcal",   group: "Other areas",       label: "USTA NorCal (Northern California)",    category: "USTA",       name: "USTA NorCal", hidden: true },
    { key: "hlta",     group: "Other areas",       label: "HLTA (Houston)",                       category: "Local",      name: "HLTA", style: "win_loss", hidden: true },
    { key: "nittl",    group: "Other areas",       label: "NITTL (Northern Illinois)",            category: "Local",      name: "NITTL", style: "win_loss", hidden: true },
    { key: "local",    group: "Other areas",       label: "Local / club league (type its name)",  category: "Local",      name: :typed, style: "win_loss" },
    { key: "other",    group: "Not listed",        label: "Other league (type its name)",         category: "Local",      name: :typed, style: "win_loss" }
  ].freeze

  # NorCal (Pacific) and HLTA / NITTL (Central) are hidden from the Create a Team
  # menu until teams get their own time zone: "Completed" and "today" run on the
  # Eastern clock (Tara, Nov 28 2026). Remove `hidden: true` once that's built.
  def self.league_menu_choices
    LEAGUE_CHOICES.reject { |c| c[:hidden] }
  end

  # Attributes for a League menu choice. "local" / "other" use the typed name.
  def self.league_choice_attributes(key, typed_name = nil)
    choice = league_menu_choices.detect { |c| c[:key] == key.to_s }
    return nil unless choice
    name = choice[:name] == :typed ? typed_name.to_s.strip.presence : choice[:name]
    { league_category: choice[:category], league_name: name, standings_style: choice[:style] }
  end

  # The League menu choice that matches this team (to pre-select it when
  # copying a team). Falls back to "other" for a league not in the list.
  def league_choice_key
    named = TennisTeam.league_menu_choices.detect { |c| c[:name].is_a?(String) && c[:name].casecmp?(league_name.to_s) }
    return named[:key] if named
    return "usta" if league_category == "USTA"
    return "cup" if league_category == "Inter-Club"
    league_name.present? ? "other" : "usta"
  end

  # Has this team advanced to a playoff level (Districts / Sectionals / Nationals)?
  def in_playoffs?
    playoff_level.present?
  end

  # The next level up from where the team is now (nil if at Nationals or unset).
  def next_playoff_level
    return PLAYOFF_LEVELS.first unless in_playoffs?
    idx = PLAYOFF_LEVELS.index(playoff_level)
    idx ? PLAYOFF_LEVELS[idx + 1] : nil
  end

  before_create :generate_join_code

  scope :usta, -> { where(league_category: "USTA") }
  scope :inter_club, -> { where(league_category: "Inter-Club") }
  scope :local, -> { where(league_category: "Local") }

  # My Teams sections, in the order Tara reads them. Every USTA team (Adult,
  # 40+, Tri-Level...) stacks under one "USTA" heading, and Inter-Club shows
  # as "Cup" (its divisions are Cup 1-6). Any other league sorts after these.
  LEAGUE_GROUP_ORDER = %w[USTA Del-Tri Bux-Mont Cup].freeze

  def self.group_by_league(teams)
    teams
      .group_by(&:league_group)
      .sort_by { |label, _| [ LEAGUE_GROUP_ORDER.index(label) || LEAGUE_GROUP_ORDER.size, label.to_s.downcase ] }
      .to_h
  end

  # Color dots for what the team wears ("Any pink & black" -> pink, black),
  # read from the captain's words. Unknown words just don't get a dot.
  COLOR_WORDS = {
    "pink" => "#ec4899", "black" => "#111827", "white" => "#ffffff", "navy" => "#1e3a8a",
    "blue" => "#2563eb", "red" => "#dc2626", "green" => "#16a34a", "yellow" => "#facc15",
    "purple" => "#7c3aed", "orange" => "#f97316", "gray" => "#9ca3af", "grey" => "#9ca3af",
    "teal" => "#14b8a6", "gold" => "#d4a017", "maroon" => "#7f1d1d", "silver" => "#c0c0c0",
    "turquoise" => "#06b6d4", "lavender" => "#c4b5fd", "coral" => "#fb7185", "aqua" => "#22d3ee"
  }.freeze

  def color_swatches
    team_colors.to_s.downcase.scan(/[a-z]+/).filter_map { |w| COLOR_WORDS[w] }.uniq
  end

  # The hero legend (QA qa-170): [name, swatch] per colour the team typed, names
  # only, so raw hex codes or numbers in the typed text ("Gold: #C9A227 1.0")
  # never show. Unknown words are skipped.
  def color_legend
    team_colors.to_s.downcase.scan(/[a-z]+/).filter_map { |w| [ w.capitalize, COLOR_WORDS[w] ] if COLOR_WORDS[w] }.uniq(&:first)
  end

  # QA qa-169: Archive Season only once the team has played a match (a result is
  # in, or a match's end time has passed), so an unplayed season can't be archived.
  def played_any_match?
    matches.any? { |m| m.result.present? || m.over? }
  end

  # The USTA refresh loop (Tara, Dec 1 2026): "Last Team Summary upload" +
  # "Upload latest Team Summary" on the team page, an "X new, Y updated,
  # Z already up to date" summary after each upload, and calendar entries the
  # file covers turned into its matches. One team first; add the other winter
  # teams here once Tara has checked this one on the live site.
  USTA_REFRESH_TEAMS = %w[kissmyacewinter].freeze

  # Every linked season of this team, oldest first (just [self] when none).
  def season_teams
    first = self
    seen = [ id ]
    while (prev = first.previous_season_team) && !seen.include?(prev.id)
      seen << prev.id
      first = prev
    end
    chain = [ first ]
    seen = [ first.id ]
    while (nxt = chain.last.next_season_team) && !seen.include?(nxt.id)
      seen << nxt.id
      chain << nxt
    end
    chain
  end

  # The newest linked season (self when there is no later one).
  def latest_season_team
    next_season_team_id ? season_teams.last : self
  end

  # Short name for the season switch: "Spring 2026", "Winter 2026-27".
  def season_label
    season_name.presence || start_date&.year&.to_s || name
  end

  def usta_refresh_loop?
    league_group == "USTA" && USTA_REFRESH_TEAMS.include?(UstaTeamSummaryParser.name_key(name))
  end

  # Who may upload the team-wide Team Summary / Match Summary.
  def can_upload_usta_summary?(user)
    return false unless user
    can_enter_results?(user) || user_id == user.id
  end

  # The My Teams section a team belongs under. Unlike league_label, this
  # folds every USTA league_name ("USTA Adult Tri-Level" etc.) into "USTA".
  def league_group
    case league_category
    when "USTA"       then "USTA"
    when "Inter-Club" then "Cup"
    else league_label
    end
  end

  # How a line (court) is won in this team's league (Tara + the league rules,
  # Nov 22 2026): Del-Tri and Bux-Mont count TOTAL GAMES across every set played
  # (timed play, unfinished sets count); USTA and Inter-Club (Cup) count SETS.
  def line_rule
    %w[Del-Tri Bux-Mont].include?(league_group) ? :games : :sets
  end

  def line_rule_text
    if line_rule == :games
      "#{league_group}: each line goes to the pair with the most total games across all sets played. An unfinished last set still counts its games."
    else
      "#{league_group}: each line goes to the pair that wins more sets."
    end
  end

  def league_display_name
    case league_category
    when "USTA"       then "USTA"
    when "Inter-Club" then "Inter-Club"
    when "Local"      then "Local Leagues"
    else league_category
    end
  end

  # The name to show the player: the real league ("Del-Tri", "Bux-Mont",
  # "USTA Middle States") when we know it, otherwise the generic category.
  # Used for the My Teams league tabs and the card sub-labels, which used to
  # hardcode "Del-Tri" for anything in the Local category.
  def league_label
    league_name.presence || league_display_name
  end

  # How this league's table is scored. Stored per team so a second local
  # league (Bux-Mont) isn't forced into Del-Tri's points layout.
  #   "points"   — Del-Tri / Inter-Club: total games won
  #   "win_loss" — Bux-Mont: W/L/T, line wins, games lost
  #   "usta"     — TennisLink layout: sets/games/percentages
  def standings_layout
    return standings_style if standings_style.present?
    %w[Local Inter-Club].include?(league_category) ? "points" : "usta"
  end

  def captain
    team_memberships.captains.first&.user
  end

  def captain?(user)
    return false unless user
    team_memberships.captains.exists?(user: user)
  end

  # Everyone on this team's Subs tab, one row each: the subs captains saved
  # to the list, plus anyone who played in a lineup without being on the
  # roster. Each row: user, saved (TeamSub or nil), times subbed, last date.
  SubRow = Struct.new(:user, :saved, :times, :last_date, keyword_init: true)

  def sub_rows
    roster_ids = team_memberships.active.pluck(:user_id)
    slots = LineupSlot.joins(lineup: :match).where(matches: { tennis_team_id: id })
                      .where.not(user_id: nil).where.not(user_id: roster_ids)
                      .pluck(:user_id, "matches.match_date")
    played = slots.group_by(&:first)
    saved = team_subs.includes(:user).index_by(&:user_id)
    ids = (saved.keys + played.keys).uniq - roster_ids
    User.where(id: ids).map do |u|
      dates = (played[u.id] || []).map(&:last)
      SubRow.new(user: u, saved: saved[u.id], times: dates.size, last_date: dates.max&.to_date)
    end.sort_by { |r| [ r.saved ? 0 : 1, -r.times, r.user.name.to_s.downcase ] }
  end

  # Anyone allowed to set the lineup: captain or co-captain. Admin users
  # also pass this check at the controller level.
  def can_set_lineup?(user)
    return false unless user
    team_memberships.where(user: user, role: %w[captain co_captain]).exists?
  end

  # Only captains, co-captains and admins enter or change match results, so
  # what's published stays accurate (Tara, Oct 16 2026).
  def can_enter_results?(user)
    return false unless user
    user.admin? || can_set_lineup?(user)
  end

  # Who may approve or decline "Ask to join" requests: captains, co-captains,
  # the team's creator and admins.
  def can_approve_joins?(user)
    return false unless user
    user.admin? || user_id == user.id || can_set_lineup?(user)
  end

  def co_captains
    team_memberships.where(role: "co_captain").includes(:user).map(&:user)
  end

  def upcoming_matches
    matches.where("match_date >= ?", Time.current).order(match_date: :asc)
  end

  # Iterates the `matches` association in Ruby so eager-loaded collections
  # (see TeamsController#index `includes(:matches)`) don't trigger extra
  # queries per team card.
  def wins_count
    matches.count { |m| m.result == "win" }
  end

  def losses_count
    matches.count { |m| m.result == "loss" }
  end

  def ties_count
    matches.count { |m| m.result == "tie" }
  end

  # "3-3", or "3-3-1" (W-L-T) once a match has been tied, so a tie is never
  # silently dropped from the record.
  def record_label
    ties = ties_count
    ties.positive? ? "#{wins_count}-#{losses_count}-#{ties}" : "#{wins_count}-#{losses_count}"
  end

  # Win percentage over played matches (for the standings table); a tie
  # counts as half a win (Bux-Mont gives each team half a point). nil when
  # nothing has been played yet so the view can show a dash.
  def win_pct
    ties = ties_count
    played = wins_count + losses_count + ties
    played.zero? ? nil : ((wins_count + ties / 2.0) / played * 100).round
  end

  # Recent results, oldest→newest: e.g. ["W", "L", "W"]. Iterates the
  # (eager-loaded) matches association in Ruby to avoid extra queries.
  def recent_form(limit = 5)
    matches.select { |m| m.result.present? }
           .sort_by(&:match_date)
           .last(limit)
           .map { |m| m.result == "win" ? "W" : (m.result == "tie" ? "T" : "L") }
  end

  def next_match
    upcoming_matches.first
  end

  def season_status
    return "past" if matches.any? && upcoming_matches.none?
    return "upcoming" if upcoming_matches.any?
    "scheduled"
  end

  def ensure_join_code!
    generate_join_code && save! if join_code.blank?
    join_code
  end

  # ── Lineup format (tells the Set Lineup form how many slots to show) ──
  #
  # USTA format: 1 singles line + 4 doubles lines = 5 lines, 9 player slots
  #   1S(1) + 1D(2) + 2D(2) + 3D(2) + 4D(2)
  #
  # Inter-Club (Cup) and Del-Tri (Local): 6 doubles lines, no singles
  #   1D(2) + 2D(2) + 3D(2) + 4D(2) + 5D(2) + 6D(2) = 12 player slots
  #
  # Returns an ordered hash of [line_type, position] => target_slot_count
  # that lineups_controller#ensure_default_slots uses to top up the slots
  # on a lineup, and that lineups/edit.html.erb iterates over to render
  # the form.
  def lineup_slot_plan
    # A published format ("1S, 3D") wins over the league default.
    if (fmt = parsed_line_format)
      plan = {}
      (1..fmt[:singles]).each { |p| plan[[ "singles", p ]] = 1 }
      (1..fmt[:doubles]).each { |p| plan[[ "doubles", p ]] = 2 }
      return plan
    end

    # USTA Tri-Level: 3 doubles lines, one per level (e.g. 4.5 / 4.0 / 3.5).
    return (1..3).to_h { |p| [ [ "doubles", p ], 2 ] } if tri_level?

    case league_category
    when "Inter-Club", "Local"
      # 6 doubles, no singles
      plan = {}
      (1..6).each { |p| plan[[ "doubles", p ]] = 2 }
      plan
    else
      # USTA: 1 singles + 4 doubles
      {
        [ "singles", 1 ] => 1,
        [ "doubles", 1 ] => 2,
        [ "doubles", 2 ] => 2,
        [ "doubles", 3 ] => 2,
        [ "doubles", 4 ] => 2
      }
    end
  end

  # "1S, 3D" -> { singles: 1, doubles: 3 }; nil when unset or unreadable.
  def parsed_line_format
    s = line_format.to_s[/(\d+)\s*S/i, 1].to_i
    d = line_format.to_s[/(\d+)\s*D/i, 1].to_i
    (s + d).positive? ? { singles: s, doubles: d } : nil
  end

  # USTA Tri-Level: each team plays three levels, one doubles line per level.
  def tri_level?
    league_category == "USTA" &&
      (team_type.to_s.match?(/tri/i) || league_name.to_s.match?(/tri-?level/i) || flight.to_s.match?(/tri level/i))
  end

  # The three levels, highest first, e.g. ["4.5", "4.0", "3.5"]. Read from the
  # flight ("Tri Level Womens 4.5-3.5 Wednesday"), else from the team rating.
  def tri_levels
    return [] unless tri_level?
    hi = flight.to_s[/(\d\.\d)\s*-\s*\d\.\d/, 1]&.to_f || rating&.to_f
    return [] unless hi&.positive?
    [ hi, hi - 0.5, hi - 1.0 ].map { |r| format("%.1f", r) }
  end

  # Level of doubles line `n` (1-based) on a Tri-Level team, else nil.
  # Line 1 is the highest level.
  def doubles_line_level(n)
    tri_levels[n.to_i - 1] if n.to_i.positive?
  end

  # Does this team's league include a singles line?
  def has_singles_line?
    lineup_slot_plan.keys.any? { |(line_type, _)| line_type == "singles" }
  end

  # How many doubles lines does this team's league use? (3, 4 or 6)
  def doubles_line_count
    lineup_slot_plan.keys.count { |(line_type, _)| line_type == "doubles" }
  end

  private

  def generate_join_code
    slug = name.to_s.parameterize
    self.join_code = "#{slug}-#{SecureRandom.hex(4)}"
  end
end
