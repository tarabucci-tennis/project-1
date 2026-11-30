# Someone asked to join a team from Find a Team (Tara, Nov 30 2026). Captains,
# co-captains, the team's creator and admins approve or decline it on the team page.
class JoinRequest < ApplicationRecord
  belongs_to :user
  belongs_to :tennis_team
  belongs_to :decided_by, class_name: "User", optional: true

  STATUSES = %w[pending approved declined].freeze
  validates :status, inclusion: { in: STATUSES }
  validates :user_id, uniqueness: { scope: :tennis_team_id }

  scope :pending, -> { where(status: "pending") }

  def pending? = status == "pending"

  # A roster spot on this team with the same name that nobody has signed in to
  # (added by a captain or a league sync). Approving links the two, so her
  # lineups and scores come with her: the captain is the one vouching for it.
  def roster_match
    tennis_team.members.where(password_digest: [ nil, "" ], sign_in_count: [ nil, 0 ])
               .where("LOWER(users.name) = ?", user.name.to_s.downcase.squish)
               .where.not(id: user_id).limit(2).to_a.then { |m| m.one? ? m.first : nil }
  end

  def approve!(by:)
    transaction do
      match = roster_match
      if match
        UserMerge.new(user, match, name: match.name).call
      elsif !tennis_team.team_memberships.active.exists?(user_id: user_id)
        TeamMembership.create!(user: user, tennis_team: tennis_team, role: "player")
      end
      update!(status: "approved", decided_by: by, decided_at: Time.current)
    end
  end

  def decline!(by:)
    update!(status: "declined", decided_by: by, decided_at: Time.current)
  end
end
