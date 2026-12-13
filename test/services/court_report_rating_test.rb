require "test_helper"

class CourtReportRatingTest < ActiveSupport::TestCase
  def line(date, winners, losers, score, level: "4.0", league: "USTA · Test")
    RatingsHistory::AppLine.new(match_date: Date.parse(date), league: league, level: level,
                                match_type: "#1 Doubles", line_type: winners.size == 1 ? "singles" : "doubles",
                                winners: winners, losers: losers, score: score)
  end

  def rate(lines, officials, **opts) = CourtReportRating.new(lines, officials: officials, **opts)

  test "starts mid-band: a 4.0 starts at 3.75, a 3.5 at 3.25" do
    r = rate([ line("2026-09-09", [ "Ann A" ], [ "Bea B" ], "6-4,6-4") ], { "ann a" => 4.0, "bea b" => 3.5 })
    assert_equal 3.75, r["Ann A"].start
    assert_equal 3.25, r["Bea B"].start
  end

  test "a 0.5 better side is expected to win 75% of the games" do
    r = rate([], {})
    assert_in_delta 0.75, r.expected_share(0.5), 0.0001
    assert_in_delta 0.5, r.expected_share(0), 0.0001
  end

  test "6-0 6-0 over an equal pair moves you more than 7-6 7-6" do
    big = rate([ line("2026-09-09", [ "Ann A" ], [ "Bea B" ], "6-0,6-0") ], { "ann a" => 4.0, "bea b" => 4.0 })
    close = rate([ line("2026-09-09", [ "Ann A" ], [ "Bea B" ], "7-6,7-6") ], { "ann a" => 4.0, "bea b" => 4.0 })
    assert big["Ann A"].raw > close["Ann A"].raw
    assert close["Ann A"].raw > 3.75
  end

  test "losing close to a stronger pair barely moves you down" do
    r = rate([ line("2026-09-09", [ "Strong S" ], [ "Weak W" ], "7-5,7-6") ], { "strong s" => 4.5, "weak w" => 4.0 })
    weak = r["Weak W"]
    assert weak.raw >= weak.start - 0.02, "close loss to a stronger player costs little or nothing"
  end

  test "partners move together" do
    r = rate([ line("2026-09-09", [ "Ann A", "Cat C" ], [ "Bea B", "Dee D" ], "6-2,6-3") ],
             { "ann a" => 4.0, "cat c" => 3.5, "bea b" => 4.0, "dee d" => 3.5 })
    assert_in_delta r["Ann A"].raw - r["Ann A"].start, r["Cat C"].raw - r["Cat C"].start, 0.0001
  end

  test "one match can move you at most the early cap, and the cap shrinks with play" do
    r = rate([ line("2026-09-09", [ "Ann A" ], [ "Bea B" ], "6-0,6-0") ], { "ann a" => 3.5, "bea b" => 4.5 }, sensitivity: 1000)
    assert_in_delta 3.25 + 0.30, r["Ann A"].raw, 0.0001
    lines = 12.times.map { |i| line("2026-09-#{10 + i}", [ "Ann A" ], [ "Bea B" ], "6-0,6-0") }
    r = rate(lines, { "ann a" => 3.5, "bea b" => 4.5 }, sensitivity: 1000)
    last = r["Ann A"].steps.last
    assert_in_delta 0.10, last.after - last.before, 0.0001
  end

  test "few matches are pulled toward the published level and matches played are counted" do
    r = rate([ line("2026-09-09", [ "Ann A" ], [ "Bea B" ], "6-0,6-0") ], { "ann a" => 3.5, "bea b" => 3.5 })
    ann = r["Ann A"]
    assert_equal 1, ann.matches
    assert ann.rating < ann.raw
    assert ann.rating > ann.start
  end

  test "defaults and unfinished lines (under 6 games) don't count" do
    r = rate([ line("2026-09-09", [ "Ann A" ], [ "Bea B" ], "3-1") ], { "ann a" => 4.0, "bea b" => 4.0 })
    assert_nil r["Ann A"]
  end

  test "local leagues count half" do
    usta = rate([ line("2026-09-09", [ "Ann A" ], [ "Bea B" ], "6-2,6-2") ], { "ann a" => 4.0, "bea b" => 4.0 })
    local = rate([ line("2026-09-09", [ "Ann A" ], [ "Bea B" ], "6-2,6-2", league: "Del-Tri · Legacy 1") ],
                 { "ann a" => 4.0, "bea b" => 4.0 })
    assert_in_delta (usta["Ann A"].raw - 3.75) / 2, local["Ann A"].raw - 3.75, 0.0001
  end

  test "a match tiebreak counts like a 6-4 set and a win is never read as a draw" do
    assert_equal [ 14, 13 ], CourtReportRating.games("6-3,2-6,1-0")
    r = rate([ line("2026-09-09", [ "Ann A" ], [ "Bea B" ], "6-7,6-7") ], { "ann a" => 4.0, "bea b" => 4.0 })
    assert r["Ann A"].raw > 3.75, "the winner always gets at least a narrow win"
  end

  test "only matches before the cut-off date count" do
    lines = [ line("2026-11-20", [ "Ann A" ], [ "Bea B" ], "6-1,6-1"), line("2026-12-05", [ "Ann A" ], [ "Bea B" ], "6-1,6-1") ]
    r = rate(lines, { "ann a" => 4.0, "bea b" => 4.0 }, through: Date.new(2026, 12, 1))
    assert_equal 1, r["Ann A"].matches
  end

  test "players with no published level start from the line level and settle over repeated runs" do
    lines = 4.times.map { |i| line("2026-09-0#{i + 1}", [ "New N" ], [ "Ann A" ], "6-1,6-1", level: "3.5") }
    r = rate(lines, { "ann a" => 4.0 })
    assert r.runs >= 2
    assert r["New N"].start > 3.25, "second run starts her where the first left her"
  end

  test "a mixed / 55 & Over line level is a pair total" do
    r = rate([ line("2026-09-09", [ "Ann A", "New N" ], [ "Bea B", "Cat C" ], "6-4,6-4", level: "7.0") ],
             { "ann a" => 3.5, "bea b" => 3.5, "cat c" => 3.5 })
    assert r["New N"].start < 4.0, "7.0 read as 3.5 each, not 6.75"
  end
end

class RatingSplitTestTest < ActiveSupport::TestCase
  test "pass rules match Tara's" do
    up45 = RatingSplitTest::Target.new(name: "X", from: 4.0, to: 4.5)
    up40 = RatingSplitTest::Target.new(name: "Y", from: 3.5, to: 4.0)
    stay = RatingSplitTest::Target.new(name: "Z", from: 4.0, to: 4.0)
    assert up45.pass?(4.01)
    assert_not up45.pass?(4.00)
    assert up40.pass?(3.51)
    assert_not up40.pass?(3.50)
    assert stay.pass?(3.51)
    assert stay.pass?(4.00)
    assert_not stay.pass?(4.01)
    assert_not stay.pass?(3.50)
  end
end
