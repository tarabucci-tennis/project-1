require "date"

# Parses a USTA TennisLink match "Scorecard" export (open a match from the
# Match Summary, then "Send To Excel"). Like the other TennisLink downloads
# it's an HTML table despite the .xls name. Unlike them it has every line:
#
#   * header  — match ID, status, home and visiting team, date played
#   * lines   — "4.0 Doubles #1": both pairs, the set scores and which side
#               won. TennisLink marks the winner with a check image
#               (imgHomePlayer / imgVisitorPlayer) and writes the set scores
#               WINNER FIRST ("7-5 4-6 1-0"), whichever side that is.
#
# Championship (Districts / Sectionals) scorecards come from TennisLink's
# Championship Reports → Match Summary → Match ID, and look different
# (checked on real AGC Aces Districts files, Dec 13 2026):
#   * header  — "Match #3189037 for USTA/MIDDLE STATES - PHILADELPHIA - …",
#               "Home Team: AGC Aces Team ID:…", "Visiting Team: …"
#   * lines   — "4.5 1 Doubles"; visiting players are lnkVPlayer1/2; the check
#               image is ALWAYS id imgVisitorPlayer, so the winner is read from
#               which side of "Vs." the check sits on.
#
# Plain string scanning, no gems. Nothing here touches the database, and
# captain phone numbers / emails in the file are never read.
class UstaScorecardParser
  Line = Struct.new(:label, :line_type, :number, :home_players, :visitor_players,
                    :winner, :sets, :state, keyword_init: true)
  Result = Struct.new(:match_id, :status, :date, :home_team, :visitor_team, :lines, :league_title, keyword_init: true) do
    def scorecard?
      lines.any? && home_team.present? && visitor_team.present?
    end

    # "Scorecard for Match # 1001 in Adult 18 & Over District Championship"
    # → "Districts". Nil for a regular-season match (or when the header
    # doesn't say). Not yet checked against a real Districts file.
    def playoff_level
      case league_title.to_s
      when /national/i  then "Nationals"
      when /sectional/i then "Sectionals"
      when /district/i  then "Districts"
      end
    end
  end

  def self.parse(html)
    new(html).parse
  end

  def initialize(html)
    @html = html.to_s
    @text = clean(@html)
  end

  def parse
    home, visitor = team_names
    Result.new(
      match_id: @text[/Scorecard for Match #\s*(\d+)/, 1] || @text[/\bMatch #\s*(\d+) for\b/, 1],
      status: @text[/Status:\s*(.*?)\s*Today's Date/i, 1]&.strip.presence,
      date: parse_date(@text[%r{Date Match Played:\s*(\d{1,2}/\d{1,2}/\d{4})}, 1]) ||
            parse_date(@text[%r{Date Scheduled:\s*(\d{1,2}/\d{1,2}/\d{4})}, 1]),
      home_team: home,
      visitor_team: visitor,
      lines: lines,
      league_title: @text[/Scorecard for Match #\s*\d+\s+in\s+(.*?)\s*Status:/i, 1]&.strip.presence || championship_title
    )
  end

  private

  # "Tri-Aces Team ID: *****" … "Tri-Hards Team ID: 3509182866"; on a
  # championship scorecard "Home Team: AGC Aces Team ID:…".
  def team_names
    cells = @html.scan(/<td[^>]*>(.*?)<\/td>/im).map { |(c)| clean(c) }
    cells.filter_map { |c| c[/\A(.+?)\s*Team ID:/, 1]&.sub(/\A(?:Home|Visiting) Team:\s*/i, "")&.strip }.first(2)
  end

  # A championship scorecard ("Championship Level" in its header) names the
  # championship by place only: "USTA/MIDDLE STATES - PHILADELPHIA" (section
  # and district) is a District Championship, the section alone Sectionals.
  # [Guess for Sectionals: no real Sectionals file seen yet.]
  def championship_title
    return nil unless @text.match?(/Championship\s+Level/i)
    where = @text[/\bMatch #\s*\d+ for\s+(.*?)\s*Date Match Played/i, 1].to_s
    return "National Championship" if where.match?(/national/i)
    where.match?(%r{\AUSTA/[^-]+?\s-\s[^-]+?\s-\s}) ? "District Championship" : "Sectional Championship"
  end

  # One table row per line, its controls numbered rptScoreCard_ctl00, _ctl01…
  def lines
    @html.scan(/<tr[^>]*>(.*?)<\/tr>/im).filter_map do |(row)|
      next unless row.include?("lnkHomePlayer")
      cells = row.scan(/<td[^>]*>(.*?)<\/td>/im).map(&:first)
      head = clean(cells.first)
      label = head[/\A(.*?(?:Singles|Doubles))/i, 1]&.strip
      next unless label

      # "#19:30 am" is line #1 at 9:30 am; "#110:00 am" is #1 at 10:00 am.
      # A championship scorecard writes "4.5 1 Doubles".
      number = (head[/#(\d)(?:\d{1,2}:\d{2})?/, 1] || head[/\b(\d)\s+(?:Singles|Doubles)/i, 1]).to_i
      label = label.sub(/\s\d\s+(Singles|Doubles)\z/i, ' \\1')
      Line.new(
        label: label,
        line_type: label =~ /singles/i ? "singles" : "doubles",
        number: number.positive? ? number : nil,
        home_players: players(row, "Home"),
        visitor_players: players(row, "Visitor"),
        winner: winner(row, cells),
        sets: clean(cells.last).scan(/\d+\s*-\s*\d+/).map { |s| s.delete(" ") },
        state: clean(row)[/\b(Completed|Default\w*|Retire\w*|Timed Match)\b/i, 1]
      )
    end
  end

  def players(row, side)
    ids = side == "Visitor" ? "(?:Visitor|V)" : side
    row.scan(/id="[^"]*lnk#{ids}Player\d"[^>]*>(.*?)<\/a>/im).map { |(n)| clean(n) }.reject(&:empty?)
  end

  # The check image's side of "Vs.". Regular scorecards also name it
  # (imgHomePlayer / imgVisitorPlayer); championship ones always say
  # imgVisitorPlayer, so its position is what counts.
  def winner(row, cells)
    vs = cells.index { |c| clean(c) == "Vs." }
    mark = cells.index { |c| c.match?(/<img[^>]*(?:mark\.gif|img(?:Home|Visitor)Player)/i) }
    return (mark < vs ? :home : :visitor) if vs && mark
    if row.include?("imgHomePlayer") then :home elsif row.include?("imgVisitorPlayer") then :visitor end
  end

  def parse_date(str)
    m = str.to_s.match(%r{(\d{1,2})/(\d{1,2})/(\d{4})})
    m && Date.new(m[3].to_i, m[1].to_i, m[2].to_i)
  rescue ArgumentError
    nil
  end

  def clean(str)
    str.to_s.gsub(/<[^>]+>/, " ").gsub("&nbsp;", " ").gsub("&amp;", "&").gsub("&#39;", "'")
       .gsub(/\s+/, " ").strip
  end
end
