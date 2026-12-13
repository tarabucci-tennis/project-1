# Tara's split test for the Court Report Rating (Dec 13 2026): known results
# of the December 1 year-end ratings. Tune ONLY on GROUP_A. GROUP_B is
# checked once at the end, with no retuning (her rule).
class RatingSplitTest
  Target = Struct.new(:name, :from, :to, keyword_init: true) do
    # Bumped to 4.5 → must finish above 4.00; bumped to 4.0 → above 3.50;
    # stayed at 4.0 → between 3.51 and 4.00.
    def pass?(rating)
      return false unless rating
      return rating > to - 0.5 if to > from
      rating > to - 0.5 && rating <= to
    end

    def goal
      to > from ? "above #{format('%.2f', to - 0.5)}" : "#{format('%.2f', to - 0.49)}–#{format('%.2f', to)}"
    end
  end

  GROUP_A = [
    Target.new(name: "Vanessa Halloran", from: 4.0, to: 4.5),
    Target.new(name: "Barbara Curran", from: 4.0, to: 4.5),
    Target.new(name: "Mary Marshall", from: 3.5, to: 4.0),
    Target.new(name: "Nese Foster", from: 3.5, to: 4.0),
    Target.new(name: "Carly Vettori", from: 3.5, to: 4.0)
  ].freeze

  GROUP_B = [
    Target.new(name: "Danielle Salsbury", from: 4.0, to: 4.5),
    Target.new(name: "Kristin Kobell", from: 3.5, to: 4.0),
    Target.new(name: "Helen Lee", from: 3.5, to: 4.0),
    Target.new(name: "Tara Bucci", from: 4.0, to: 4.0)
  ].freeze

  Row = Struct.new(:target, :player, keyword_init: true) do
    def rating = player&.rating
    def matches = player&.matches || 0
    def pass? = target.pass?(rating)
  end

  # The year-end ratings were published December 1 2026: only earlier matches count.
  THROUGH = Date.new(2026, 12, 1)

  # Every test player's level BEFORE December 1 (Tara gave them), so players
  # with no Court Report account still start in the right band.
  def self.starting_levels
    (GROUP_A + GROUP_B).to_h { |t| [ t.name.downcase, t.from ] }
  end

  def self.rating(**params)
    CourtReportRating.new(RatingsHistory.lines, extra_officials: starting_levels, through: THROUGH, **params)
  end

  def self.rows(rating, group)
    group.map { |t| Row.new(target: t, player: rating[t.name]) }
  end
end
