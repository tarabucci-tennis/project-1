# Tara (Dec 11 2026): "any team that uploads matches is a match. They're always
# going to be a match unless somebody types in a friendly or a round robin."
# League games captains added to the team calendar ("Kiss My Ace Winter vs
# Ball Busters", kind "Match") were calendar entries that can't hold scores
# until someone tapped "Make this a match". This turns every such entry into a
# real match (same date, time, place, notes) and removes the calendar copy.
# Friendlies, clinics, round robins, lessons etc. are left alone. An entry whose
# team already has a match that day against the same opponent is skipped.
class CalendarGamesBecomeMatches < ActiveRecord::Migration[8.1]
  def up
    TeamEvent.reset_column_information
    Match.reset_column_information
    TeamEvent.includes(:tennis_team).find_each do |event|
      next unless event.tennis_team && event.should_be_match?

      opp = TeamEvent.opponent_from(event.title_without_side, event.tennis_team.name).to_s.downcase.squish
      day = event.event_date
      dup = event.tennis_team.matches.where(match_date: day.beginning_of_day..day.end_of_day)
                 .any? { |m| m.opponent.to_s.downcase.squish == opp }
      next if dup

      event.convert_to_match!
    rescue ActiveRecord::RecordInvalid => e
      say "Skipped calendar entry #{event.id}: #{e.message}"
    end
  end

  def down
  end
end
