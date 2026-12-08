# A casual round robin a player organizes and shares by link. Anyone with the
# link adds their name; there's no limit. Courts come from the sign-ups
# (every 4 names = 1 court). Anyone past a full court is on the waitlist,
# first come first served, until enough join to make another court. The
# organizer generates set-by-set doubles lineups (see FriendlyLineupGenerator),
# can swap players, mark sets played, and regenerate unplayed sets.
#
# (The old `courts` column is no longer used: courts are worked out from names.)
class Friendly < ApplicationRecord
  PER_COURT = FriendlyLineupGenerator::PER_COURT
  MIN_PLAYERS = PER_COURT

  belongs_to :organizer, class_name: "User"
  has_many :spots, -> { order(:created_at, :id) }, class_name: "FriendlySpot", dependent: :destroy
  has_many :scores, -> { order(:court) }, class_name: "FriendlyScore", dependent: :destroy

  serialize :lineup, coder: JSON
  serialize :court_levels, coder: JSON

  # Round robin vs friendly (Tara, Nov 24 2026: "people might not understand"
  # a round robin booked as a "Friendly"). The name people see. Both work the
  # same: full courts only, partners rotate every set, extras wait until 4
  # more join (nobody sits out a set).
  KINDS = { "round_robin" => "Round robin", "friendly" => "Friendly" }.freeze
  validates :kind, inclusion: { in: KINDS.keys }

  def round_robin?
    kind == "round_robin"
  end

  # Friendlies are singles or doubles; round robins are always doubles
  # (Tara, Nov 24 2026: "friendlies are usually 4 people or 2 people").
  FORMATS = { "doubles" => "Doubles", "singles" => "Singles" }.freeze
  validates :format, inclusion: { in: FORMATS.keys }
  before_validation { self.format = "doubles" if round_robin? || format.blank? }

  def singles?
    !round_robin? && format == "singles"
  end

  # Players per court: 2 for singles, 4 for doubles.
  def per_court
    singles? ? 2 : PER_COURT
  end

  def kind_label
    KINDS.fetch(kind, "Friendly")
  end

  validates :starts_at, presence: true
  validate :ends_after_start

  # The form asks for a date plus start/end times picked from a list (friendlies
  # end the same day). Blank end time means no end time.
  attr_writer :start_date, :start_time, :end_time

  def start_date
    defined?(@start_date) ? @start_date : starts_at&.to_date&.iso8601
  end

  def start_time
    defined?(@start_time) ? @start_time : starts_at&.strftime("%H:%M")
  end


  def end_time
    defined?(@end_time) ? @end_time : ends_at&.strftime("%H:%M")
  end

  # How long the court is booked. Most reservations are 90 minutes or
  # 2 hours, so those are one tap; "custom" uses end_time, "none" = no end.
  DURATIONS = { "90" => 90, "120" => 120 }.freeze
  attr_writer :duration

  def duration
    return @duration if defined?(@duration)
    return "none" unless ends_at && starts_at
    mins = ((ends_at - starts_at) / 60).round
    DURATIONS.key(mins) || "custom"
  end

  before_validation :apply_start_time, :apply_end_time
  # No name typed: call it what it is ("Round robin" / "Friendly").
  before_validation { self.title = kind_label if title.blank? || (title == "Friendly" && round_robin?) }
  validates :sets_count, numericality: { only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 3 }

  # Courts available (Tara, Dec 7 2026): how many courts the organizer booked.
  # Blank = no limit (courts come from the names, as before). With a limit,
  # anyone past the last booked court goes on the waitlist.
  MAX_COURTS = 20
  validates :max_courts, numericality: { only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: MAX_COURTS },
                         allow_nil: true
  before_validation { self.max_courts = nil if max_courts.to_i <= 0 }

  # Group by level (Tara, Dec 7 2026): see FriendlyLineupGenerator.
  LEVEL_MODES = {
    "any" => "Mix all levels",
    "same" => "Same level on each court (3.5s with 3.5s)",
    "adjacent" => "Neighbouring levels can mix (3.5 with 4.0, 4.0 with 4.5)",
    "courts" => "I'll pick a level for each court"
  }.freeze
  LEVEL_CHOICES = [ 2.5, 3.0, 3.5, 4.0, 4.5, 5.0, 5.5 ].freeze
  validates :level_mode, inclusion: { in: LEVEL_MODES.keys }
  before_validation { self.level_mode = "any" if level_mode.blank? }

  def by_level?
    level_mode != "any"
  end

  def level_mode_label
    LEVEL_MODES.fetch(level_mode, LEVEL_MODES["any"])
  end

  # A player's level: what the organizer set on their spot, else the USTA
  # rating on their account, else nil (guests who were never given one).
  def level_for(spot)
    lv = spot.level || spot.user&.ntrp_rating
    lv&.to_f
  end

  # { "Ann" => 3.5, "Bea" => nil, ... } for everyone playing.
  def levels_by_name
    playing_spots.to_h { |s| [ s.name, level_for(s) ] }
  end

  # Levels per court (Tara, Dec 8 2026), in court order; nil = any level.
  def court_level_list
    Array(court_levels).map { |v| Float(v, exception: false) }
  end

  def court_level_at(index)
    court_level_list[index]
  end

  # Organizer saves one level per court ("" = any). Extra entries past the
  # courts in play are kept, so a court that comes back keeps its level.
  def set_court_levels!(values)
    list = Array(values).first(MAX_COURTS).map do |v|
      f = Float(v, exception: false)
      LEVEL_CHOICES.include?(f) ? f : nil
    end
    list.pop while list.any? && list.last.nil?
    update!(court_levels: list)
  end

  # "4.0", "3.5–4.0" or "No level" for one court of a lineup. In "courts"
  # mode, a court the organizer gave a level shows that level.
  def court_level_label(court, index = nil)
    if level_mode == "courts"
      target = index && court_level_at(index)
      return target ? format_level(target) : "Any level"
    end
    vals = court.map { |n| levels_by_name[n] }.uniq
    known = vals.compact.sort
    return "No level" if known.empty?
    text = known.size == 1 ? format_level(known.first) : "#{format_level(known.first)}–#{format_level(known.last)}"
    vals.include?(nil) ? "#{text} + no level" : text
  end

  def format_level(value)
    "%.1f" % value
  end

  before_create { self.token ||= SecureRandom.urlsafe_base64(9) }

  def scores_locked?
    scores_locked_at.present?
  end

  # Friendlies a user organized or has a spot in.
  scope :involving, ->(user) {
    where(organizer_id: user.id).or(where(id: FriendlySpot.where(user_id: user.id).select(:friendly_id)))
  }
  # Archived friendlies (Tara, Nov 23 2026) drop out of every list but are kept,
  # and the organizer can restore them from the Friendlies page.
  scope :unarchived, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }

  def archived?
    archived_at.present?
  end

  # Starts today or later on the players' (Eastern) clock. Lists also drop the
  # ones already over (#over?), so a friendly moves to Past once it ends.
  scope :upcoming, -> { where("starts_at >= ?", PlayClock.now.beginning_of_day) }

  # Everyone signed up and not marked out for today, in sign-up order.
  def active_spots
    spots.select(&:in_lineup)
  end

  # Full courts only: every 4 names (2 for singles) = 1 court.
  # Capped at the courts booked, if the organizer said how many.
  def courts_needed
    from_names = FriendlyLineupGenerator.courts_for(active_spots.size, per_court)
    max_courts ? [ from_names, max_courts ].min : from_names
  end

  # Every booked court is full: more names only lengthen the waitlist.
  def courts_full?
    max_courts.present? && courts_needed >= max_courts
  end

  # The first 4-per-court names play; anyone past a full court waits
  # (first come, first served) until enough join to fill another court.
  # Full courts only, for round robins AND friendlies (Tara, Nov 24 2026:
  # "nobody wants to take time to go to a round robin and then sit out"):
  # the first 4 per court play every set; anyone extra waits until 4 more join.
  def playing_spots
    active_spots.first(courts_needed * per_court)
  end

  def waitlist
    active_spots.drop(playing_spots.size)
  end

  # Nobody sits out a set any more: extras wait instead (kept for old views).
  def sitting_per_set
    0
  end

  def player_names
    playing_spots.map(&:name)
  end

  # How many more names fill the next court.
  def players_for_next_court
    per_court - (active_spots.size % per_court)
  end

  # "9:00 – 11:00 AM", "11:30 AM – 1:00 PM", or just "9:00 AM".
  def time_label
    start = starts_at.strftime("%-l:%M %p")
    return start unless ends_at
    finish = ends_at.strftime("%-l:%M %p")
    if starts_at.strftime("%p") == ends_at.strftime("%p")
      "#{starts_at.strftime('%-l:%M')} – #{finish}"
    else
      "#{start} – #{finish}"
    end
  end

  # Where it's played, for display and maps: a known Bux-Mont / Del-Tri club
  # (full saved address) or whatever the organizer typed, split into name /
  # street / town. Responds like a Club (name, address, address_lines,
  # full, maps_url) so the same 📍 block can show it.
  Place = Struct.new(:name, :address, keyword_init: true) do
    def address_lines
      street, rest = address.to_s.split(/,\s*/, 2)
      [ street, rest ].compact_blank
    end

    def full
      [ name, address ].compact_blank.join(", ")
    end

    def maps_url
      "https://www.google.com/maps/search/?api=1&query=#{ERB::Util.url_encode(full)}"
    end
  end

  def place
    text = location.to_s.squish
    return nil if text.blank?
    club = ClubDirectory.leagues.lazy.map { |league| ClubDirectory.find(text, league: league) }.find(&:itself)
    return club if club && club.address.present? && !text.match?(/\d/)

    first, rest = text.split(/,\s*/, 2)
    if first.match?(/\A\d/)
      Place.new(name: nil, address: text)
    else
      Place.new(name: first, address: rest)
    end
  end

  # Over once its end time has passed (no end time: start + 2 h), on the
  # players' clock (times are stored wall-clock Eastern). Tara, Nov 23 2026: a
  # finished friendly goes to Past friendlies, not "Coming up" with Completed.
  def over?
    (ends_at || starts_at + PlayClock::DEFAULT_LENGTH) <= PlayClock.now
  end
  alias_method :done?, :over?

  # ── Lineup ──────────────────────────────────────────────────────────
  # lineup = { "sets" => [ { "courts" => [[a, b, c, d], ...], "sitting" => [...], "done" => bool,
  #                          "scores" => [[6, 4], nil, ...] (optional, one per court) } ] }

  def lineup_sets
    Array((lineup || {})["sets"])
  end

  def lineup?
    lineup_sets.any?
  end

  def can_generate?
    playing_spots.size >= per_court
  end

  # Builds every set that hasn't been marked played. Played sets stay as they
  # are and count toward fairness (partners, opponents and sit-outs).
  def generate_lineup!(rng: Random.new)
    raise ArgumentError, "needs at least #{per_court} players" unless can_generate?

    old = lineup_sets
    played = old.first(sets_count).select { |s| s["done"] }
    gen = FriendlyLineupGenerator.new(player_names, history: played, rng: rng, per_court: per_court,
                                      levels: levels_by_name, level_mode: level_mode, court_levels: court_level_list)
    sets = (0...sets_count).map { |i| old[i]&.dig("done") ? old[i] : gen.next_set }
    update!(lineup: { "sets" => sets })
  end

  # Swap two players inside one set. Positions are "c-i" (court c, place i)
  # or "s-i" (sitting out, place i).
  def swap_players!(set_index, pos_a, pos_b)
    sets = lineup_sets.deep_dup
    set = sets[set_index.to_i]
    return false if set.nil? || set["done"]

    a = slot_ref(set, pos_a)
    b = slot_ref(set, pos_b)
    return false unless a && b

    va = a[0][a[1]]
    vb = b[0][b[1]]
    a[0][a[1]] = vb
    b[0][b[1]] = va
    # Never pair two people twice (Tara, Nov 24 2026: "every player plays
    # with a different person each time"). Refuse a swap that would.
    planned = sets.first(sets_count)
    @swap_repeat = (repeat_partners(planned) - repeat_partners(lineup_sets.first(sets_count))).first
    return false if @swap_repeat
    set.delete("scores") # the pairs changed, so any scores no longer fit
    update!(lineup: { "sets" => sets })
  end

  # The pair a refused swap would have repeated, e.g. ["Amy", "Jen"].
  attr_reader :swap_repeat

  # Pairs who partner more than once across the given sets.
  def repeat_partners(sets)
    counts = Hash.new(0)
    sets.each do |s|
      Array(s["courts"]).each do |p1, p2, p3, p4|
        next if p3.nil? # singles: no partners
        counts[[ p1, p2 ].sort] += 1
        counts[[ p3, p4 ].sort] += 1
      end
    end
    counts.select { |_, n| n > 1 }.keys
  end

  # Optional score for one court in a set: games for the first pair (left) and
  # the second pair (right). Both blank clears it. Kept in set["scores"], one
  # entry per court ([a, b] or nil).
  def set_court_score!(set_index, court_index, a, b)
    sets = lineup_sets.deep_dup
    set = sets[set_index.to_i]
    ci = court_index.to_i
    return false if set.nil? || ci.negative? || ci >= Array(set["courts"]).size

    a = a.to_s.strip
    b = b.to_s.strip
    scores = Array(set["scores"]).dup
    scores.fill(nil, scores.size...Array(set["courts"]).size)
    if a.empty? && b.empty?
      scores[ci] = nil
    else
      ga = Integer(a, 10, exception: false)
      gb = Integer(b, 10, exception: false)
      return false unless ga && gb && ga.between?(0, 99) && gb.between?(0, 99)
      scores[ci] = [ ga, gb ]
    end
    set["scores"] = scores
    update!(lineup: { "sets" => sets })
  end

  def court_score(set, court_index)
    Array(set["scores"])[court_index]
  end

  def mark_set_done!(set_index, done)
    sets = lineup_sets.deep_dup
    return false unless sets[set_index.to_i]
    sets[set_index.to_i]["done"] = done
    update!(lineup: { "sets" => sets })
  end

  # Someone dropped out and someone else took their place on the playing
  # list: put the new player into the dropped player's exact spots in every
  # unplayed set, leaving everyone else where they were. Played sets are
  # history and never change. If the numbers don't line up (e.g. a court was
  # added), nothing is swapped and the organizer is asked to regenerate.
  #
  # One mapping is used for every set, so a sub always takes the SAME
  # person's place in each set. (Mapping set by set could hand a sub one
  # player's spot in Set 1 and another's in Set 2, repeating partners.)
  def sync_lineup_names!
    return unless lineup?
    playing = player_names
    sets = lineup_sets.deep_dup
    unplayed = sets.reject { |set| set["done"] }
    slots = unplayed.flat_map { |set| Array(set["courts"]).flatten + Array(set["sitting"]) }.uniq
    gone  = slots.reject { |n| playing.include?(n) }
    fresh = playing.reject { |n| slots.include?(n) }
    return if gone.empty? || gone.size != fresh.size

    swap = gone.zip(fresh).to_h
    unplayed.each do |set|
      set["courts"]  = Array(set["courts"]).map { |court| court.map { |n| swap.fetch(n, n) } }
      set["sitting"] = Array(set["sitting"]).map { |n| swap.fetch(n, n) }
      set.delete("scores")
    end
    update!(lineup: { "sets" => sets })
  end

  # Partnerships that appear in more than one set, e.g. after a swap:
  # [ [ ["Ann", "Bea"], [1, 2] ], ... ] (names, set numbers).
  def repeated_partnerships
    seen = Hash.new { |h, k| h[k] = [] }
    lineup_sets.first(sets_count).each_with_index do |set, si|
      Array(set["courts"]).each do |a, b, c, d|
        next if c.nil? # singles: no partners
        [ [ a, b ], [ c, d ] ].each { |pair| seen[pair.compact.sort] << si + 1 if pair.compact.size == 2 }
      end
    end
    seen.select { |_, sets| sets.size > 1 }.to_a
  end

  # Sign-ups changed since the unplayed sets were made?
  def lineup_out_of_date?
    return false unless lineup?
    return true if lineup_sets.size != sets_count
    want = player_names.sort
    lineup_sets.reject { |s| s["done"] }.any? { |s| (Array(s["courts"]).flatten + Array(s["sitting"])).sort != want }
  end

  def spot_for(user)
    user && spots.detect { |s| s.user_id == user.id }
  end

  def to_param
    token
  end

  private

  def apply_start_time
    return unless defined?(@start_date) || defined?(@start_time)
    date = Date.iso8601(start_date.to_s) rescue nil
    hh, mm = start_time.to_s.strip.split(":").map { |x| Integer(x, 10, exception: false) }
    self.starts_at = (date && hh) ? Time.zone.local(date.year, date.month, date.day, hh, mm.to_i) : nil
  end

  def apply_end_time
    if defined?(@duration)
      case @duration.to_s
      when *DURATIONS.keys then return self.ends_at = starts_at && starts_at + DURATIONS[@duration.to_s].minutes
      when "none" then return self.ends_at = nil
      end
    end
    return unless defined?(@end_time)
    hh, mm = @end_time.to_s.strip.split(":").map { |x| Integer(x, 10, exception: false) }
    self.ends_at = (hh && starts_at) ? starts_at.change(hour: hh, min: mm.to_i) : nil
  end

  def ends_after_start
    return unless ends_at && starts_at
    errors.add(:base, "End time must be after the start time") if ends_at <= starts_at
  end

  def slot_ref(set, pos)
    kind, idx = pos.to_s.split("-", 2)
    idx = Integer(idx, exception: false)
    return nil if idx.nil?
    if kind == "s"
      list = set["sitting"]
    else
      court = Integer(kind, exception: false)
      list = court && set["courts"][court]
    end
    list && idx >= 0 && idx < list.size ? [ list, idx ] : nil
  end
end
