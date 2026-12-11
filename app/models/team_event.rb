class TeamEvent < ApplicationRecord
  belongs_to :tennis_team

  KINDS = %w[practice clinic friendly].freeze

  validates :title, presence: true
  validates :event_date, presence: true
  # The calendar offers Friendly and Clinic, or "Something else…" where a
  # captain types her own kind ("Lesson", "Team dinner"); that text is stored
  # in kind as typed.
  validates :kind, presence: true, length: { maximum: 30 }

  scope :upcoming, -> { where("event_date >= ?", PlayClock.today).order(event_date: :asc) }
  scope :chronological, -> { order(event_date: :asc) }

  # "Practice" was folded into "Friendly" (Oct 2026). Older practice rows are
  # left as they are in the database and simply shown as friendlies.
  # Used for colours: one of practice/clinic/friendly, else "other".
  def display_kind
    return "friendly" if kind == "practice"
    KINDS.include?(kind) ? kind : "other"
  end

  # "6:30 PM", however it was typed; nil if none.
  def time_label
    LineStartTime.normalize(start_time)
  end

  def kind_label
    case display_kind
    when "clinic"   then "Clinic"
    when "friendly" then "Friendly"
    else kind.to_s.squish
    end
  end

  # A calendar entry a captain added as a match ("Match", "Tournament"):
  # anything that isn't a friendly or a clinic.
  def match_like?
    display_kind == "other"
  end

  # Not a team match even when typed under "Something else…".
  NOT_A_MATCH = /round[\s-]*robin|friendly|clinic|lesson|practice|drill|dinner|party|social|meeting|banquet/i

  # A league game that should be a real Match (so it can hold scores), not a
  # calendar entry (Tara, Dec 11 2026: "They're always going to be a match
  # unless somebody types in a friendly or a round robin"). True when it isn't a
  # friendly/clinic/round robin/lesson… and it names an opponent ("vs
  # Smashers", "@ Smashers") or was added as a "Match" / "Playoff".
  def should_be_match?
    return false unless match_like?
    return false if "#{kind} #{title}".match?(NOT_A_MATCH)
    opponent.present? || kind.to_s.match?(/match|playoff/i)
  end

  # Turns this entry into a real match (same date, time, place and notes) and
  # removes the calendar copy. Returns the match.
  def convert_to_match!
    team = tennis_team
    match = nil
    self.class.transaction do
      match = team.matches.create!(
        opponent:   self.class.opponent_from(title_without_side, team.name),
        home_away:  side&.downcase,
        match_date: self.class.match_time_for(event_date, start_time),
        match_time: start_time,
        location:   location,
        notes:      notes
      )
      destroy!
    end
    match
  end

  # Stored as the wall-clock time typed, like matches added with Add Match.
  # No usable time ("Morning", blank) → noon, so the match doesn't drop off
  # Upcoming at midnight.
  def self.match_time_for(date, start_time)
    text = start_time.to_s
    parsed = text.match?(/\d/) ? (Time.zone.parse("#{date} #{text}") rescue nil) : nil
    parsed || Time.zone.local(date.year, date.month, date.day, 12)
  end

  def playoff?
    "#{kind} #{title}".match?(/playoff/i)
  end

  # Over once its end time has passed (Eastern), not at midnight.
  def over?
    PlayClock.over?(event_date, start_time)
  end

  # "Kiss My Ace Winter vs Ball Busters (Away)" → "Away"; "… @ Smashers" → "Away".
  def side
    t = title.to_s
    return Regexp.last_match(1).capitalize if t =~ /\((home|away)\)/i || t =~ /[\s\-–·]\(?(home|away)\)?\s*\z/i
    return "Away" if t =~ /\s@\s/
    nil
  end

  # The title without "(Away)" / "- Home" at the end.
  def title_without_side
    title.to_s.sub(/\s*[\-–·]?\s*\(?\b(home|away)\b\)?\s*\z/i, "").squish
  end

  # "Over Served vs Smashers" → "Smashers"; nil when the title doesn't name an
  # opponent ("Bux-Mont Playoffs", "Team dinner").
  def opponent
    team = tennis_team&.name.to_s.squish
    t = title_without_side
    named = t.match?(/(?:\A|\s)(?:vs?\.?|versus|@)\s+\S/i)
    starts_with_team = team.present? && t.downcase.start_with?(team.downcase) && t.length > team.length
    return nil unless named || starts_with_team
    self.class.opponent_from(t, team)
  end

  # "Over Served vs Smashers" / "vs. Smashers" / "@ Smashers" → "Smashers".
  def self.opponent_from(title, team_name)
    t = title.to_s.squish
    t = t.sub(/\A#{Regexp.escape(team_name.to_s.squish)}\s*/i, "") if team_name.present?
    t = t.sub(/\A.*?(?:\A|\s|\b)(?:vs?\.?|versus|@)\s+/i, "")
    t.sub(/\A[\-–:·]\s*/, "").presence || title.to_s.squish
  end
end
