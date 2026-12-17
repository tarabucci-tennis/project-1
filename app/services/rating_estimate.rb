# Court Report rating estimate — our own guess at where a player sits on the
# NTRP scale, from USTA lines only (Tara, Dec 13 2026). It is NOT an official
# USTA or NTRP rating and is not copied from any other site.
#
# HOW IT WORKS (plain version, also shown to admins on the Ratings page):
#
#   1. Everyone starts somewhere. A player with an official USTA level starts in
#      the middle of that level's band (a 4.0 covers 3.51–4.00, so 3.75). A
#      player we know nothing about starts in the middle of the line's level
#      (the flight / Tri-Level line), else DEFAULT_START.
#   2. Each line, oldest first: the two sides' current numbers (a doubles side
#      = the average of the pair) predict what share of the games each side
#      should win. EXPECT_PER_POINT: a side 0.5 better should win ~75%.
#   3. Do better than predicted and that match rates you higher; worse, lower.
#      match rating = your number + (actual share − expected share) / EXPECT_PER_POINT,
#      capped at ±MATCH_CAP. Partners get the same change (like USTA does).
#   4. Your number = your starting point (worth START_WEIGHT matches) blended
#      with your last RECENT match ratings, so one match can't swing it.
#   5. Run twice: the second time, players with no official level start from
#      where the first run left them, so opponents we'd never seen before are
#      judged by how they actually played.
#
# Lines with fewer than MIN_GAMES games (defaults, retirements) don't count,
# the same rule USTA uses for a valid match.
class RatingEstimate
  EXPECT_PER_POINT = 0.5   # expected game share gained per 1.0 of rating gap
  MATCH_CAP        = 0.5   # most one match can rate you above/below your number
  START_WEIGHT     = 3     # the starting point counts like this many matches
  RECENT           = 12    # only the most recent match ratings count
  MIN_GAMES        = 6     # a valid match has at least 6 games played
  MIN_TO_SHOW      = 3     # fewer matches than this → "needs 3+ matches"
  DEFAULT_START    = 3.25  # nothing known: middle of the 3.5 band
  TREND_STEP       = 0.02  # smaller moves than this read as "steady"

  # Who sees the numbers. Everyone's numbers: admins only (Dec 13 2026).
  # Your OWN number: every signed-in player, on her own Ratings page (Tara, Dec 13 2026).
  SHOW_TO_EVERYONE = false
  WIN_FLOOR        = 0.52  # a win always counts as at least a narrow win

  def self.visible_to?(user)
    user.present? && (SHOW_TO_EVERYONE || user.admin?)
  end

  # True on the player's own page (same person by name), or for admins.
  def self.visible_for?(user, name)
    return false unless user.present?
    visible_to?(user) || (RatedLine.name_key(user.name).present? && RatedLine.name_key(user.name) == RatedLine.name_key(name))
  end

  # One line from one player's side.
  Step = Struct.new(:line, :match_rating, :after, keyword_init: true)

  Player = Struct.new(:name, :start, :official, :steps, keyword_init: true) do
    def matches = steps.size
    def enough? = matches >= MIN_TO_SHOW
    def rating = steps.last&.after || start

    # The NTRP level this number falls in: 3.51–4.00 → 4.0.
    def level
      ((rating * 2).ceil / 2.0).clamp(1.5, 7.0)
    end

    # :up / :down / :steady, comparing now with 3 matches ago.
    def trend
      return :steady if steps.size < 2
      before = steps.size > 3 ? steps[-4].after : start
      diff = rating - before
      return :steady if diff.abs < TREND_STEP
      diff.positive? ? :up : :down
    end

    # line → Step, for the match history table.
    def step_for(line) = steps.find { |s| s.line.equal?(line) }
  end

  def self.for_lines(lines, officials: nil)
    new(lines, officials: officials)
  end

  # officials: { "jane smith" => 4.0 } — USTA levels by lowercased name.
  # Defaults to every Court Report user with a USTA rating.
  def initialize(lines, officials: nil)
    @lines = lines.select { |l| l.match_date }.sort_by(&:match_date)
    @officials = officials || User.where.not(ntrp_rating: nil).pluck(:name, :ntrp_rating)
                                  .to_h { |n, r| [ n.to_s.downcase.squish, r.to_f ] }
    first = run({})
    unknown_starts = first.reject { |key, _| @officials.key?(key) }.transform_values(&:rating)
    @players = run(unknown_starts)
  end

  # The player's estimate (Player) by name, or nil if they have no lines.
  def [](name)
    key = RatedLine.name_key(name)
    key && @players[key]
  end

  def players = @players.values

  # Middle of a level's band: 4.0 → 3.75.
  def self.band_middle(level)
    level.to_f - 0.25
  end

  private

  def run(unknown_starts)
    players = {}
    @lines.each do |line|
      won_games, lost_games = games(line)
      next if won_games + lost_games < MIN_GAMES

      winners = side(line.winners, line, players, unknown_starts)
      losers  = side(line.losers, line, players, unknown_starts)
      next if winners.empty? || losers.empty?

      w_now = average(winners.map(&:rating))
      l_now = average(losers.map(&:rating))
      actual = [ won_games.to_f / (won_games + lost_games), WIN_FLOOR ].max
      expected = (0.5 + (w_now - l_now) * EXPECT_PER_POINT).clamp(0.05, 0.95)
      change = ((actual - expected) / EXPECT_PER_POINT).clamp(-MATCH_CAP, MATCH_CAP)

      winners.each { |p| record(p, line, p.rating + change) }
      losers.each  { |p| record(p, line, p.rating - change) }
    end
    players
  end

  def side(names, line, players, unknown_starts)
    names.filter_map do |n|
      key = RatedLine.name_key(n)
      next unless key
      players[key] ||= Player.new(name: RatedLine.clean_name(n), steps: [],
                                  official: @officials[key],
                                  start: starting_point(key, line, unknown_starts))
    end
  end

  def starting_point(key, line, unknown_starts)
    return self.class.band_middle(@officials[key]) if @officials[key].to_f.positive?
    return unknown_starts[key] if unknown_starts.key?(key)
    level = line.level.to_s[/\d(\.\d)?/].to_f
    level.positive? ? self.class.band_middle(level) : DEFAULT_START
  end

  def record(player, line, match_rating)
    match_rating = match_rating.round(4)
    recent = (player.steps.map(&:match_rating) + [ match_rating ]).last(RECENT)
    after = (START_WEIGHT * player.start + recent.sum) / (START_WEIGHT + recent.size)
    player.steps << Step.new(line: line, match_rating: match_rating, after: after.round(4))
  end

  # Total games for the winning and losing side ("6-3,4-6,1-0", winner first).
  # A match tiebreak in place of a 3rd set ("1-0", or "10-8" typed out) counts
  # like a close set, 6-4: as one game, a 6-3, 2-6, 1-0 win read as a 9-9 draw.
  def games(line)
    line.score.to_s.split(",").each_with_index.reduce([ 0, 0 ]) do |(w, l), (set, i)|
      a, b = set.strip.match(/\A(\d{1,2})-(\d{1,2})/)&.captures&.map(&:to_i)
      next [ w, l ] unless a && b
      a, b = (a > b ? [ 6, 4 ] : [ 4, 6 ]) if i == 2 && (a + b == 1 || [ a, b ].max >= 10)
      [ w + a, l + b ]
    end
  end

  def average(values) = values.sum / values.size.to_f
end
