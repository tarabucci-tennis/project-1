# Court Report Rating (estimate) — Tara's spec, Dec 13 2026. A dynamic rating
# from match scores, meant to track close to the USTA year-end NTRP rating.
# NOT an official USTA rating, nothing copied from any other site.
#
# How it works (plain version):
#   1. Start: the middle of the player's published USTA band (4.0 → 3.75).
#      No published level: the middle of the line's level, else DEFAULT_START.
#   2. Each match, oldest first: each side's number (doubles = the pair's
#      average) predicts its share of the games. A side 0.5 better should win
#      75% of the games (EXPECTED_AT_HALF).
#   3. Each player moves by SENSITIVITY × (actual share − expected share) ×
#      the league's weight, never more than this match's cap: EARLY_CAP for a
#      first match, shrinking by CAP_STEP a match down to LATE_CAP.
#   4. Repeat the season until no number changes by more than SETTLE (players
#      with no published level start the next run where the last one left them).
#   5. The number shown blends the start (worth START_WEIGHT matches) with the
#      result, so 1 or 2 matches can't swing it.
# Not counted: lines under MIN_GAMES games (defaults, retirements, unfinished).
class CourtReportRating
  DEFAULTS = {
    sensitivity: 1.0,       # how hard a surprise result moves you
    early_cap: 0.30,        # most a first match can move you
    late_cap: 0.10,         # most a match can move you after ~10 matches
    cap_step: 0.02,         # the cap shrinks by this much a match
    start_weight: 3,        # the start counts like this many matches
    expected_at_half: 0.75  # game share expected from a 0.5 better side
  }.freeze

  MIN_GAMES     = 6
  MIN_TO_SHOW   = 3
  DEFAULT_START = 3.25
  WIN_FLOOR     = 0.52   # a win always counts as at least a narrow win
  SETTLE        = 0.005
  MAX_RUNS      = 12
  TREND_STEP    = 0.02
  # USTA counts in full; local leagues half (timed play, penalty games).
  LEAGUE_WEIGHTS = { usta: 1.0, local: 0.5 }.freeze

  Step = Struct.new(:line, :before, :after, :expected, :actual, keyword_init: true)

  Player = Struct.new(:name, :start, :official, :steps, :start_weight, keyword_init: true) do
    def matches = steps.size
    def enough? = matches >= MIN_TO_SHOW
    def raw = steps.last&.after || start

    # The number shown: the start blended in, worth start_weight matches.
    def rating
      ((start_weight * start + matches * raw) / (start_weight + matches).to_f).round(2)
    end

    def trend
      return :steady if steps.size < 2
      before = steps.size > 3 ? steps[-4].after : start
      diff = raw - before
      return :steady if diff.abs < TREND_STEP
      diff.positive? ? :up : :down
    end

    def step_for(line) = steps.find { |s| s.line.equal?(line) }
  end

  attr_reader :params, :runs

  # officials: { "jane smith" => 4.0 } by lowercased name (defaults to users).
  # through: only matches before this date count (the split test stops at the
  # December 1 year-end ratings). extra_officials: more known USTA levels.
  def initialize(lines, officials: nil, extra_officials: {}, through: nil, **params)
    @params = DEFAULTS.merge(params)
    @lines = lines.select(&:match_date).select { |l| through.nil? || l.match_date < through }.sort_by(&:match_date)
    @officials = (officials || User.where.not(ntrp_rating: nil).pluck(:name, :ntrp_rating)
                                   .to_h { |n, r| [ n.to_s.downcase.squish, r.to_f ] }).merge(extra_officials)
    settle!
  end

  def [](name)
    key = RatedLine.name_key(name)
    key && @players[key]
  end

  def players = @players.values

  def self.band_middle(level) = level.to_f - 0.25

  # Share of games expected for a side `gap` better (gap 0.5 → expected_at_half).
  def expected_share(gap)
    p = @params[:expected_at_half]
    1.0 / (1.0 + ((1 - p) / p)**(gap / 0.5))
  end

  # Total games (winner first) — a match tiebreak as 3rd set counts as 6-4.
  def self.games(score)
    score.to_s.split(",").each_with_index.reduce([ 0, 0 ]) do |(w, l), (set, i)|
      a, b = set.strip.match(/\A(\d{1,2})-(\d{1,2})/)&.captures&.map(&:to_i)
      next [ w, l ] unless a && b
      a, b = (a > b ? [ 6, 4 ] : [ 4, 6 ]) if i == 2 && (a + b == 1 || [ a, b ].max >= 10)
      [ w + a, l + b ]
    end
  end

  private

  def settle!
    starts = {}
    @runs = 0
    loop do
      @runs += 1
      @players = run(starts)
      next_starts = @players.reject { |k, _| @officials[k].to_f.positive? }.transform_values(&:raw)
      moved = next_starts.map { |k, v| (v - starts.fetch(k, v)).abs }.max.to_f
      done = @runs > 1 && moved < SETTLE
      starts = next_starts
      break if done || @runs >= MAX_RUNS
    end
  end

  def run(starts)
    players = {}
    @lines.each do |line|
      won, lost = self.class.games(line.score)
      next if won + lost < MIN_GAMES

      winners = side(line.winners, line, players, starts)
      losers  = side(line.losers, line, players, starts)
      next if winners.empty? || losers.empty?

      gap = average(winners.map(&:raw)) - average(losers.map(&:raw))
      expected = expected_share(gap)
      actual = [ won.to_f / (won + lost), WIN_FLOOR ].max
      surprise = (actual - expected) * @params[:sensitivity] * weight(line)

      winners.each { |p| move(p, line, surprise, expected, actual) }
      losers.each  { |p| move(p, line, -surprise, 1 - expected, 1 - actual) }
    end
    players
  end

  def move(player, line, change, expected, actual)
    cap = [ @params[:early_cap] - @params[:cap_step] * player.matches, @params[:late_cap] ].max
    before = player.raw
    after = (before + change.clamp(-cap, cap)).round(4)
    player.steps << Step.new(line: line, before: before, after: after,
                             expected: expected.round(3), actual: actual.round(3))
  end

  def weight(line)
    league = line.respond_to?(:league) ? line.league.to_s : ""
    league.match?(/del-?tri|bux-?mont|cup|inter-?club/i) ? LEAGUE_WEIGHTS[:local] : LEAGUE_WEIGHTS[:usta]
  end

  def side(names, line, players, starts)
    names.filter_map do |n|
      key = RatedLine.name_key(n)
      next unless key
      players[key] ||= Player.new(name: RatedLine.clean_name(n), steps: [], official: @officials[key],
                                  start: starting_point(key, line, starts),
                                  start_weight: @params[:start_weight])
    end
  end

  def starting_point(key, line, starts)
    return self.class.band_middle(@officials[key]) if @officials[key].to_f.positive?
    return starts[key] if starts.key?(key)
    level = line.level.to_s[/\d+(\.\d)?/].to_f
    level /= 2 if level > 5.5 # mixed / 55 & Over levels are a pair's total (7.0 → 3.5 each)
    level.positive? ? self.class.band_middle(level) : DEFAULT_START
  end

  def average(values) = values.sum / values.size.to_f
end
