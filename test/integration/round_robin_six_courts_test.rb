require "test_helper"

# A big round robin (Tara, Dec 7 2026): 24 people = 6 courts, end to end
# through the real pages, plus the counts either side of a full court.
class RoundRobinSixCourtsTest < ActionDispatch::IntegrationTest
  setup do
    @org = User.create!(name: "Big RR Organizer", email: "big-rr@example.com", password: "tennis-123")
    post session_path, params: { email: @org.email, password: "tennis-123" }
  end

  def book_with(n)
    post friendlies_path, params: { friendly: { kind: "round_robin", title: "", start_date: 2.days.from_now.to_date.iso8601,
                                                start_time: "09:00", duration: "120", sets_count: 3 } }
    rr = Friendly.order(:id).last
    n.times { |i| rr.spots.create!(name: "Player #{i + 1}") }
    rr.reload
  end

  test "24 players: 6 full courts every set, nobody twice in a set, no repeat partners, page shows all 6" do
    rr = book_with(24)
    assert_equal 6, rr.courts_needed
    assert_empty rr.waitlist

    post friendly_lineup_path(rr)
    follow_redirect!
    assert_response :success

    sets = rr.reload.lineup_sets
    assert_equal 3, sets.size
    sets.each do |set|
      courts = set["courts"]
      assert_equal 6, courts.size
      assert courts.all? { |c| c.size == 4 }
      assert_equal rr.player_names.sort, courts.flatten.sort, "all 24 play, each exactly once"
      assert_empty Array(set["sitting"])
    end
    assert_empty rr.repeat_partners(sets)

    (1..6).each { |c| assert_select ".cr-fr-court-label", text: "Court #{c}" }
    assert_select ".cr-fr-court-label", text: "Court 7", count: 0
    assert_select "select[name='score[court]'] option[value='6']"

    patch friendly_court_score_path(rr, set: 0, court: 5), params: { a: 6, b: 3 }
    assert_equal [ 6, 3 ], rr.reload.court_score(rr.lineup_sets[0], 5)
  end

  test "23, 25 and 27 players: full courts only, extras on the waitlist" do
    { 23 => [ 5, 3 ], 25 => [ 6, 1 ], 27 => [ 6, 3 ] }.each do |n, (courts, waiting)|
      rr = book_with(n)
      assert_equal courts, rr.courts_needed, "#{n} players"
      assert_equal waiting, rr.waitlist.size, "#{n} players"
      post friendly_lineup_path(rr)
      follow_redirect!
      assert_response :success
      assert_match(/#{waiting} on the waitlist/, response.body)
      rr.reload.lineup_sets.each do |set|
        assert_equal courts, set["courts"].size
        assert_equal rr.player_names.sort, set["courts"].flatten.sort
      end
      assert_empty rr.repeat_partners(rr.lineup_sets)
    end
  end

  test "courts available: 28 names with 6 courts booked = 6 courts, 4 on the waitlist" do
    rr = book_with(28)
    patch friendly_path(rr), params: { friendly: { max_courts: "6" } }
    rr.reload
    assert_equal 6, rr.max_courts
    assert_equal 6, rr.courts_needed
    assert rr.courts_full?
    assert_equal 4, rr.waitlist.size
    assert_equal (1..24).map { |i| "Player #{i}" }, rr.player_names, "first come, first served"

    post friendly_lineup_path(rr)
    follow_redirect!
    assert_match(/all 6 courts full · 4 on the waitlist/, response.body)
    assert rr.reload.lineup_sets.all? { |set| set["courts"].size == 6 }
    assert_select ".cr-fr-court-label", text: "Court 7", count: 0

    # No limit again: back to every 4 names = a court.
    patch friendly_path(rr), params: { friendly: { max_courts: "" } }
    assert_nil rr.reload.max_courts
    assert_equal 7, rr.courts_needed
  end

  test "courts by level: same level per court, neighbours mix, guests get a level from the organizer" do
    rr = book_with(0)
    i = 0
    { 4.5 => 8, 4.0 => 9, 3.5 => 5 }.each do |lv, n|
      n.times do
        u = User.create!(name: "Lv #{i += 1}", email: "lv#{i}@example.com", password: "tennis-123", ntrp_rating: lv)
        rr.spots.create!(name: u.name, user: u)
      end
    end
    g1 = rr.spots.create!(name: "Guest One")
    g2 = rr.spots.create!(name: "Guest Two")

    patch friendly_path(rr), params: { friendly: { level_mode: "same" } }
    get friendly_path(rr)
    assert_match(/2 players have no level/, response.body)
    assert_select ".cr-fr-list select[name=level]", count: 24

    patch friendly_spot_level_path(rr, spot_id: g1.id), params: { level: "3.5" }
    patch friendly_spot_level_path(rr, spot_id: g2.id), params: { level: "3.5" }
    patch friendly_spot_level_path(rr, spot_id: g2.id), params: { level: "9.9" } # not a level: cleared
    assert_nil g2.reload.level
    patch friendly_spot_level_path(rr, spot_id: g2.id), params: { level: "3.5" }
    rr.reload
    assert_equal 3.5, rr.level_for(g2.reload)
    assert_equal 4.5, rr.level_for(rr.spots.first)

    levels = rr.levels_by_name
    spans = lambda do |sets|
      sets.flat_map { |set| set["courts"].map { |c| c.map { |n| levels[n] }.minmax.then { |lo, hi| hi - lo } } }
    end

    post friendly_lineup_path(rr)
    follow_redirect!
    sets = rr.reload.lineup_sets
    assert sets.all? { |set| set["courts"].size == 6 }
    # 8 × 4.5, 9 × 4.0, 7 × 3.5: two pure 4.5 courts, two pure 4.0, one 4.0/3.5 court, one pure 3.5.
    assert spans.call(sets).all? { |s| s <= 0.5 }
    assert_equal 1, sets.first["courts"].count { |c| c.map { |n| levels[n] }.uniq.size > 1 }
    assert_empty rr.repeat_partners(sets)
    assert_select ".cr-fr-court-label", text: /Court 1 · 4\.5/

    patch friendly_path(rr), params: { friendly: { level_mode: "adjacent" } }
    post friendly_lineup_path(rr)
    sets = rr.reload.lineup_sets
    assert spans.call(sets).all? { |s| s <= 0.5 }, "never 3.5 with 4.5"
    assert sets.any? { |set| set["courts"].any? { |c| c.map { |n| levels[n] }.uniq.size > 1 } }, "neighbours do mix"
    assert_empty rr.repeat_partners(sets)
  end

  test "mix all levels stays the default" do
    rr = book_with(8)
    assert_equal "any", rr.level_mode
    assert_nil rr.max_courts
    get friendly_path(rr)
    assert_select "select[name=level]", count: 0
  end

  test "levels per court: organizer sets Court 1–2 = 4.0, Courts 3–6 = 3.5; players pick their own level" do
    rr = book_with(0)
    patch friendly_path(rr), params: { friendly: { level_mode: "courts" } }
    assert_equal "courts", rr.reload.level_mode

    # Players pick their own level when they add their name (signed out = guest).
    reset!
    8.times { |i| post claim_friendly_path(rr), params: { name: "Four #{i}", level: "4.0" }; reset! }
    16.times { |i| post claim_friendly_path(rr), params: { name: "ThreeFive #{i}", level: "3.5" }; reset! }
    rr.reload
    assert_equal 24, rr.spots.size
    assert_equal 4.0, rr.level_for(rr.spots.find_by(name: "Four 0"))

    # A guest can change their own level, not someone else's.
    post claim_friendly_path(rr), params: { name: "Late Guest", level: "4.5" }
    late = rr.reload.spots.find_by(name: "Late Guest")
    assert_equal 4.5, late.level.to_f
    patch friendly_spot_level_path(rr, spot_id: late.id), params: { level: "4.0" }
    assert_equal 4.0, late.reload.level.to_f
    other = rr.spots.find_by(name: "Four 0")
    patch friendly_spot_level_path(rr, spot_id: other.id), params: { level: "3.0" }
    assert_equal 4.0, other.reload.level.to_f, "can't change someone else's level"

    # Organizer sets the court levels.
    post session_path, params: { email: @org.email, password: "tennis-123" }
    patch friendly_court_levels_path(rr), params: { levels: [ "4.0", "4.0", "3.5", "3.5", "3.5", "3.5" ] }
    assert_equal [ 4.0, 4.0, 3.5, 3.5, 3.5, 3.5 ], rr.reload.court_level_list
    get friendly_path(rr)
    assert_select "form#court-levels select[name='levels[]']", count: 6
    assert_match(/Court 1: 4\.0 · Court 2: 4\.0 · Court 3: 3\.5/, response.body)

    post friendly_lineup_path(rr)
    follow_redirect!
    levels = rr.reload.levels_by_name
    rr.lineup_sets.each do |set|
      set["courts"].first(2).each { |c| assert c.all? { |n| levels[n] == 4.0 }, "courts 1–2 are all 4.0: #{c}" }
      set["courts"].drop(2).each { |c| assert c.all? { |n| levels[n] == 3.5 }, "courts 3–6 are all 3.5: #{c}" }
    end
    assert_empty rr.repeat_partners(rr.lineup_sets)
    assert_select ".cr-fr-court-label", text: /Court 1 · 4\.0/
    assert_select ".cr-fr-court-label", text: /Court 6 · 3\.5/

    # Organizer swaps two players across courts in set 1: it sticks, later sets stay as they were.
    set2_before = rr.lineup_sets[1]
    a = rr.lineup_sets[0]["courts"][0][0]
    b = rr.lineup_sets[0]["courts"][2][0]
    patch swap_friendly_lineup_path(rr), params: { set: 0, a: "0-0", b: "2-0" }
    rr.reload
    assert_equal b, rr.lineup_sets[0]["courts"][0][0]
    assert_equal a, rr.lineup_sets[0]["courts"][2][0]
    assert_equal set2_before, rr.lineup_sets[1]
  end
end
