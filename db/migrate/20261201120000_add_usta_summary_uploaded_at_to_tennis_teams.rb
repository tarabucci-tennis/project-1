# When a captain last saved a TennisLink Team Summary for this team, shown on
# the team page ("Last Team Summary upload"). Adds one empty column; nothing
# existing changes.
class AddUstaSummaryUploadedAtToTennisTeams < ActiveRecord::Migration[8.1]
  def change
    add_column :tennis_teams, :usta_summary_uploaded_at, :datetime
  end
end
