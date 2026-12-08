# Builds fair doubles rounds ("sets") for a social round robin.
#
#   gen = FriendlyLineupGenerator.new(names, history: played_sets)
#   gen.next_set # => { "courts" => [[a, b, c, d], ...], "sitting" => [...], "done" => false }
#
# A court is [a, b, c, d] meaning "a + b vs c + d". Courts = players / 4
# (rounded down); everyone else sits that set.
#
# Fairness, in priority order:
#   1. Sit-outs: whoever has sat least sits next (missing a set because you
#      weren't there yet counts as sitting), so nobody sits twice before
#      everyone has sat once. Ties go to whoever sat longest ago.
#   2. New partners every set whenever possible.
#   3. New opponents where possible.
#
# Levels (Tara, Dec 7 2026), optional: pass levels: { name => 3.5, ... } (nil =
# no level) and level_mode:
#   "any"      - ignore levels (the default, same as before).
#   "same"     - one level per court (3.5s with 3.5s). When a level doesn't
#                fill whole courts, the extras share a court with the nearest
#                level. Players with no level are kept together the same way.
#   "adjacent" - neighbouring levels may share a court (3.5 with 4.0, 4.0 with
#                4.5), never two steps apart (3.5 with 4.5) unless the numbers
#                force it.
#   "courts"   - the organizer sets a level per court (court_levels: [4.0, 3.5,
#                nil, ...], nil = any level). Each court fills with players of
#                its level first, then the nearest level; courts with no level
#                take whoever is left. Courts with the same level share their
#                players, so partners still rotate.
# In both level modes the two pairs on a court are kept as even as possible
# (3.5 + 4.0 vs 3.5 + 4.0, not 3.5 + 3.5 vs 4.0 + 4.0). Levels outrank
# partners: a court of four 3.5s still gets new partners each set (three
# ways to pair four people = three sets).
class FriendlyLineupGenerator
  PER_COURT = 4
  TRIES = 60
  PARTNER_COST = 100
  OPPONENT_COST = 10
  LEVEL_COST = 1000   # per level step (0.5) beyond what the mode allows
  BALANCE_COST = 20   # per 0.5 difference between the two pairs' totals
  LEVEL_STEP = 0.5
  LEVEL_MODES = %w[any same adjacent courts].freeze
  NO_LEVEL_DISTANCE = 99

  def self.courts_for(player_count, per_court = PER_COURT)
    player_count.to_i / per_court
  end

  # per_court: 4 = doubles ([a, b, c, d] = a+b vs c+d), 2 = singles ([a, b] = a vs b).
  def initialize(names, history: [], rng: Random.new, per_court: PER_COURT, levels: {}, level_mode: "any", court_levels: [])
    @per_court = per_court
    @levels = (levels || {}).transform_values { |v| v.nil? ? nil : v.to_f }
    @level_mode = LEVEL_MODES.include?(level_mode.to_s) ? level_mode.to_s : "any"
    @court_levels = Array(court_levels).map { |v| v.nil? ? nil : v.to_f }
    @names = names.uniq
    @rng = rng
    @partners = Hash.new(0)
    @opponents = Hash.new(0)
    @sat = Hash.new(0)
    @last_sat = Hash.new(-1)
    @round = 0
    history.each { |set| record(set) }
  end

  def next_set
    courts = self.class.courts_for(@names.size, @per_court)
    raise ArgumentError, "needs at least #{@per_court} players" if courts < 1

    sitting = pick_sitters(@names.size - courts * @per_court)
    playing = @names - sitting
    drawn = if @level_mode == "courts" then courts_by_target(playing)
    elsif levels? then pools(playing).flat_map { |pool| best_courts(pool) }
    else best_courts(playing)
    end
    set = { "courts" => drawn, "sitting" => sitting, "done" => false }
    record(set)
    set
  end

  private

  def record(set)
    courts = Array(set["courts"])
    on_court = courts.flatten
    @names.each do |n|
      next if on_court.include?(n)
      @sat[n] += 1
      @last_sat[n] = @round
    end
    courts.each do |a, b, c, d|
      if c.nil? # singles: a vs b
        @opponents[key(a, b)] += 1
        next
      end
      @partners[key(a, b)] += 1
      @partners[key(c, d)] += 1
      [ a, b ].each { |x| [ c, d ].each { |y| @opponents[key(x, y)] += 1 } }
    end
    @round += 1
  end

  def pick_sitters(count)
    return [] if count <= 0
    @names.sort_by { |n| [ @sat[n], @last_sat[n], @rng.rand ] }.first(count)
  end

  def best_courts(playing)
    return best_singles(playing) if @per_court == 2

    best = nil
    best_cost = nil
    TRIES.times do
      groups = playing.shuffle(random: @rng).each_slice(PER_COURT).map { |g| best_pairing(g) }
      groups = improve(groups)
      cost = groups.sum { |g| court_cost(g) }
      best, best_cost = groups, cost if best_cost.nil? || cost < best_cost
      break if best_cost.zero?
    end
    best
  end

  # Singles: pair players so nobody meets the same opponent again if avoidable.
  def best_singles(playing)
    best = nil
    best_cost = nil
    TRIES.times do
      courts = playing.shuffle(random: @rng).each_slice(2).to_a
      cost = courts.sum { |a, b| @opponents[key(a, b)] * OPPONENT_COST + level_cost([ a, b ]) }
      best, best_cost = courts, cost if best_cost.nil? || cost < best_cost
      break if best_cost.zero?
    end
    best
  end

  # The best of the three ways to split four players into two pairs.
  def best_pairing(group)
    a, b, c, d = group
    [ [ a, b, c, d ], [ a, c, b, d ], [ a, d, b, c ] ].shuffle(random: @rng).min_by { |g| court_cost(g) }
  end

  # Swap players between courts while that lowers the total cost.
  def improve(groups)
    loop do
      improved = false
      groups.each_index do |i|
        ((i + 1)...groups.size).each do |j|
          before = court_cost(groups[i]) + court_cost(groups[j])
          groups[i].each do |x|
            groups[j].each do |y|
              gi = best_pairing(groups[i].map { |p| p == x ? y : p })
              gj = best_pairing(groups[j].map { |p| p == y ? x : p })
              next unless court_cost(gi) + court_cost(gj) < before
              groups[i] = gi
              groups[j] = gj
              improved = true
              break
            end
            break if improved
          end
        end
      end
      break unless improved
    end
    groups
  end

  def court_cost((a, b, c, d))
    PARTNER_COST * (@partners[key(a, b)] + @partners[key(c, d)]) +
      OPPONENT_COST * [ a, b ].sum { |x| [ c, d ].sum { |y| @opponents[key(x, y)] } } +
      level_cost([ a, b, c, d ]) + balance_cost(a, b, c, d)
  end

  def levels?
    @level_mode != "any"
  end

  # Level groups ("pools") for this set. Players are sorted by level (highest
  # first, no level last; ties shuffled so the odd one out changes) and cut
  # into courts. Courts that fit together under the mode join one pool, and
  # each pool's courts are drawn up on their own, so partners rotate inside a
  # level but never across. "adjacent" draws the groups from the top in odd
  # sets and from the bottom in even ones, so with 3.5s, 4.0s and 4.5s the
  # 4.0s play with the 4.5s one set and with the 3.5s the next.
  def pools(playing)
    sorted = playing.shuffle(random: @rng).sort_by.with_index { |n, i| [ @levels[n].nil? ? 1 : 0, -(@levels[n] || 0), i ] }
    bands = sorted.each_slice(@per_court).to_a
    from_bottom = @level_mode == "adjacent" && @round.odd?
    bands = bands.reverse if from_bottom
    groups = bands.each_with_object([]) do |band, acc|
      if acc.any? && fits_together?(acc.last + band)
        acc.last.concat(band)
      else
        acc << band.dup
      end
    end
    from_bottom ? groups.reverse : groups
  end

  # "courts" mode: seat players on courts by the court's level, then draw up
  # each group of same-level courts together. Returns courts in court order.
  def courts_by_target(playing)
    count = playing.size / @per_court
    targets = Array.new(count) { |i| @court_levels[i] }
    remaining = playing.shuffle(random: @rng)
    seats = Array.new(count) { [] }
    level_courts = (0...count).select { |i| targets[i] }.sort_by { |i| [ -targets[i], i ] }
    # 1. Players whose level matches the court exactly (random pick when there are more).
    level_courts.each do |i|
      exact = remaining.select { |n| @levels[n] && (@levels[n] - targets[i]).abs < 1e-9 }.first(@per_court)
      seats[i].concat(exact)
      remaining -= exact
    end
    # 2. Fill the gaps with the nearest level (no level = last resort).
    level_courts.each do |i|
      need = @per_court - seats[i].size
      next unless need.positive?
      pick = remaining.sort_by.with_index { |n, k| [ level_distance(n, targets[i]), k ] }.first(need)
      seats[i].concat(pick)
      remaining -= pick
    end
    # 3. Courts with no level take everyone else.
    (0...count).reject { |i| targets[i] }.each { |i| seats[i] = remaining.shift(@per_court) }

    result = Array.new(count)
    (0...count).group_by { |i| targets[i] }.each_value do |idxs|
      drawn = best_courts(idxs.flat_map { |i| seats[i] })
      idxs.each_with_index { |ci, k| result[ci] = drawn[k] }
    end
    result
  end

  def level_distance(name, target)
    @levels[name] ? (@levels[name] - target).abs : NO_LEVEL_DISTANCE
  end

  def fits_together?(group)
    vals = group.map { |n| @levels[n] }
    return vals.uniq.size == 1 if @level_mode == "same"
    known = vals.compact
    return known.empty? if known.size < vals.size # no level only with no level
    known.max - known.min <= LEVEL_STEP + 1e-9
  end

  # How far a court is from what the level mode allows.
  def level_cost(group)
    return 0 unless levels?
    return 0 if @level_mode == "courts" # who plays on which court was settled when seating
    rated = group.map { |n| @levels[n] }
    known = rated.compact
    cost = 0
    cost += LEVEL_COST if known.any? && known.size < rated.size # rated + unrated together
    return cost if known.size < 2
    steps = ((known.max - known.min) / LEVEL_STEP).round
    allowed = @level_mode == "adjacent" ? 1 : 0
    cost + LEVEL_COST * [ steps - allowed, 0 ].max
  end

  # Keep the two pairs even when everyone on the court has a level.
  def balance_cost(a, b, c, d)
    return 0 unless levels?
    vals = [ a, b, c, d ].map { |n| @levels[n] }
    return 0 if vals.any?(&:nil?)
    BALANCE_COST * (((vals[0] + vals[1]) - (vals[2] + vals[3])).abs / LEVEL_STEP).round
  end

  def key(x, y)
    x < y ? [ x, y ] : [ y, x ]
  end
end
