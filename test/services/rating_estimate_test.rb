require "test_helper"

class RatingEstimateTest < ActiveSupport::TestCase
  def line(date, winners, losers, score, level: "4.0")
    RatingsHistory::AppLine.new(match_date: Date.parse(date), league: "USTA · Test", level: level,
                                match_type: "#1 Doubles", line_type: winners.size == 1 ? "singles" : "doubles",
                                winners: winners, losers: losers, score: score)
  end

  test "everyone starts mid-band of their USTA level; a 4.0 starts at 3.75" do
    est = RatingEstimate.new([ line("2026-09-09", [ "Ann A" ], [ "Bea B" ], "6-4,6-4") ],
                             officials: { "ann a" => 4.0, "bea b" => 4.0 })
    assert_equal 3.75, est["Ann A"].start
    assert est["Ann A"].rating > 3.75, "winning an even match moves you up"
    assert est["Bea B"].rating < 3.75
  end

  test "partners move together and doubles sides average the pair" do
    est = RatingEstimate.new([ line("2026-09-09", [ "Ann A", "Cat C" ], [ "Bea B", "Dee D" ], "6-1,6-2") ],
                             officials: { "ann a" => 4.0, "cat c" => 3.5, "bea b" => 4.0, "dee d" => 3.5 })
    ann, cat = est["Ann A"], est["Cat C"]
    assert_in_delta ann.steps.first.match_rating - ann.start, cat.steps.first.match_rating - cat.start, 0.0001
  end

  test "a heavy favourite who barely wins goes down; an underdog who keeps it close goes up" do
    est = RatingEstimate.new([ line("2026-09-09", [ "Strong S" ], [ "Weak W" ], "7-6,6-7,1-0") ],
                             officials: { "strong s" => 4.5, "weak w" => 3.5 })
    assert est["Strong S"].rating < est["Strong S"].start
    assert est["Weak W"].rating > est["Weak W"].start
  end

  test "one blowout can't swing the number more than the cap allows" do
    est = RatingEstimate.new([ line("2026-09-09", [ "Ann A" ], [ "Bea B" ], "6-0,6-0") ],
                             officials: { "ann a" => 3.5, "bea b" => 3.5 })
    ann = est["Ann A"]
    assert_in_delta ann.start + RatingEstimate::MATCH_CAP, ann.steps.first.match_rating, 0.0001
    # Blended with the starting point (worth 3 matches): moves a quarter of the way.
    assert_in_delta ann.start + RatingEstimate::MATCH_CAP / 4, ann.rating, 0.0001
  end

  test "defaults and short matches don't count" do
    est = RatingEstimate.new([ line("2026-09-09", [ "Ann A" ], [ "Bea B" ], "1-0"),
                               line("2026-09-10", [ "Ann A" ], [ "Bea B" ], "") ], officials: {})
    assert_nil est["Ann A"]
  end

  test "needs 3 matches before it shows, and reports the level band" do
    lines = %w[2026-09-09 2026-09-16 2026-09-23].map { |d| line(d, [ "Ann A" ], [ "Bea B" ], "6-3,6-3") }
    est = RatingEstimate.new(lines.first(2), officials: { "ann a" => 4.0, "bea b" => 4.0 })
    assert_not est["Ann A"].enough?
    est = RatingEstimate.new(lines, officials: { "ann a" => 4.0, "bea b" => 4.0 })
    ann = est["Ann A"]
    assert ann.enough?
    assert_equal :up, ann.trend
    assert_equal 4.0, ann.level, "#{ann.rating} sits in the 4.0 band (3.51–4.00)"
  end

  test "unknown players start from the line's level" do
    est = RatingEstimate.new([ line("2026-09-09", [ "New N" ], [ "Who W" ], "6-4,6-4", level: "4.5") ], officials: {})
    assert_operator est["Who W"].start, :<, 4.5
    assert_operator est["Who W"].start, :>, 3.5
  end

  test "names match whatever the case or extra notes" do
    est = RatingEstimate.new([ line("2026-09-09", [ "ann a" ], [ "Bea B (timed match)" ], "6-4,6-4") ],
                             officials: { "ann a" => 4.0 })
    assert est["Ann A"]
    assert est["BEA B"]
  end

  test "admins only for now" do
    assert_not RatingEstimate::SHOW_TO_EVERYONE
    assert RatingEstimate.visible_to?(User.new(admin: true))
    assert_not RatingEstimate.visible_to?(User.new(admin: false))
    assert_not RatingEstimate.visible_to?(nil)
  end

  test "a match-tiebreak win counts like a close set, and any win counts as at least a narrow win" do
    officials = { "ann a" => 4.0, "bea b" => 4.0 }
    tb = RatingEstimate.new([ line("2026-09-09", [ "Ann A" ], [ "Bea B" ], "6-3,2-6,1-0") ], officials: officials)
    assert tb["Ann A"].rating > 3.75, "an even-match tiebreak win moves you up (was read as a 9-9 draw)"
    long = RatingEstimate.new([ line("2026-09-09", [ "Ann A" ], [ "Bea B" ], "6-3,2-6,10-8") ], officials: officials)
    assert_in_delta tb["Ann A"].rating, long["Ann A"].rating, 0.0001
    lopsided = RatingEstimate.new([ line("2026-09-09", [ "Ann A" ], [ "Bea B" ], "7-5,0-6,1-0") ], officials: officials)
    assert lopsided["Ann A"].rating > 3.75, "fewer games but the win still counts"
  end

  test "players see their own estimate; only admins see everyone's" do
    tara = User.new(name: "Tara Bucci", admin: false)
    assert RatingEstimate.visible_for?(tara, "tara bucci")
    assert_not RatingEstimate.visible_for?(tara, "Jody Staples")
    assert RatingEstimate.visible_for?(User.new(name: "Boss", admin: true), "Jody Staples")
    assert_not RatingEstimate.visible_for?(nil, "Tara Bucci")
  end
end
