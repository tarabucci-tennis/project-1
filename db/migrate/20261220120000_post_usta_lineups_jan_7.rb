# Data update (Tara, Dec 20 2026): "Add all the lineups for USTA". Posts every
# USTA lineup that is out and still ahead, as the captain sent it:
#   - Kiss My Ace Winter vs Ringers, Thu Jan 7 2027 at HPTA-Riverside Tennis
#     Club (Jaclyn's TennisLink lineup email, Dec 19). TennisLink lists every
#     line at "4:00 AM" (junk), so no time is set.
# Over Served has no lineup out yet for Jan 6; AGC Aces Districts (Dec 5-6)
# is over.
#
# Safe:
#   - A match whose lineup already has players on it is left alone (a captain
#     set it on the site).
#   - Players are found by name (team first, then everyone); a name the site
#     doesn't know is added as a name-only player, like a written-in sub.
#   - Nothing is emailed (only the Set lineup page sends lineup emails).
#   - Safe to run again.
class PostUstaLineupsJan7 < ActiveRecord::Migration[8.1]
  # team, date, match time, opponent (nil = not named), playoff level,
  # place, home/away, lines: [line_type, position, start time, players]
  MATCHES = [
    {
      team: "Kiss My Ace Winter", date: [ 2027, 1, 7 ], time: nil, opponent: "Ringers",
      playoff_level: nil, location: "HPTA-Riverside Tennis Club, 600 Righters Ferry Rd, Bala Cynwyd, PA 19004",
      home_away: "away",
      lines: [
        [ "singles", 1, nil, [ "Tara Bucci" ] ],
        [ "doubles", 1, nil, [ "Helen Lee", "Jackie Zivitz" ] ],
        [ "doubles", 2, nil, [ "Nicole Costelloe", "Lynn Sundblad" ] ],
        [ "doubles", 3, nil, [ "Christina Faidley", "Rebecca Feinberg" ] ]
      ]
    }
  ].freeze

  def up
    claimed = []
    MATCHES.each do |spec|
      team = find_team(spec[:team])
      unless team
        say "#{spec[:team]}: no current team with that name, skipped"
        next
      end

      match = find_or_build_match(team, spec, claimed)
      claimed << match.id if match.persisted?
      label = "#{team.name} #{match.match_date.to_date} #{spec[:time]}"

      if match.persisted? && match.lineup && match.lineup.lineup_slots.where.not(user_id: nil).exists?
        say "#{label}: already has a lineup on the site, left alone"
        next
      end

      if match.new_record?
        match.save!
        claimed << match.id
        say "#{label}: match added"
      end
      if spec[:playoff_level] && team.playoff_level.blank?
        team.update_column(:playoff_level, spec[:playoff_level])
      end

      post_lineup(team, match, spec)
      say "#{label}: lineup posted"
    end
  end

  def down
    # Data update — no automatic rollback.
  end

  private

  def find_team(name)
    key = UstaTeamSummaryParser.name_key(name)
    TennisTeam.where(archived: false).detect { |t| UstaTeamSummaryParser.name_key(t.name) == key }
  end

  # The team's match that day: same opponent, else same time, else the only
  # match that day without a known opponent. Otherwise a new match.
  def find_or_build_match(team, spec, claimed)
    y, m, d = spec[:date]
    day = team.matches.where(match_date: Time.zone.local(y, m, d).all_day).reject { |x| claimed.include?(x.id) }
    time = LineStartTime.normalize(spec[:time])
    opp = spec[:opponent] && name_key(spec[:opponent])

    match = day.detect { |x| opp && x.opponent.present? && name_key(x.opponent).include?(opp) }
    match ||= day.detect { |x| time && LineStartTime.normalize(x.match_time) == time }
    if match.nil? && spec[:opponent].nil?
      open = day.select { |x| x.opponent.blank? || x.opponent.to_s.match?(/\A(tba|tbd)\z/i) }
      match = open.first if open.size == 1
    end
    if match.nil? && spec[:playoff_level].nil?
      match = day.first if day.size == 1
    end

    match ||= team.matches.new(match_date: Time.zone.local(y, m, d, 12, 0), opponent: spec[:opponent] || "TBA")
    match.match_time = spec[:time] if match.match_time.blank?
    match.location = spec[:location] if match.location.blank?
    match.home_away = spec[:home_away] if match.home_away.blank? && spec[:home_away]
    match.playoff_level = spec[:playoff_level] if match.playoff_level.blank? && spec[:playoff_level]
    match.save! if match.persisted? && match.changed?
    match
  end

  def post_lineup(team, match, spec)
    lineup = match.lineup || match.create_lineup!
    lineup.lineup_slots.where(user_id: nil).delete_all
    match_time = LineStartTime.normalize(match.match_time)
    now = Time.current

    spec[:lines].each do |line_type, position, start_time, names|
      time = LineStartTime.normalize(start_time)
      time = nil if time == match_time
      names.each do |name|
        user = person(team, name)
        next if lineup.lineup_slots.exists?(user_id: user.id)
        lineup.lineup_slots.create!(
          user: user, line_type: line_type, position: position, start_time: time,
          confirmation: "confirmed", confirmed_at: now
        )
      end
    end
    lineup.update!(published: true, published_at: lineup.published_at || now)
  end

  def person(team, name)
    key = name_key(name)
    return tara if key == "tara bucci" && tara

    found = team.members.to_a.select { |u| name_key(u.name) == key }
    found = User.where.not(name: [ nil, "" ]).to_a.select { |u| name_key(u.name) == key } if found.empty?
    found.min_by { |u| [ u.email.present? ? 0 : 1, u.id ] } || User.create!(name: name)
  end

  def tara
    @tara ||= User.find_by(email: "tarabucci@gmail.com")
  end

  def name_key(name)
    DuplicatePeople.key(name.to_s.tr("’‘", "''"))
  end
end
