require "test_helper"

# Beta tag popup + one-time welcome card + admin feedback page (Tara, Nov 24 2026).
class BetaFeedbackTest < ActionDispatch::IntegrationTest
  setup do
    @me = User.create!(name: "Beta Player", email: "beta-player@example.com", password: "tennis-123")
    @admin = User.create!(name: "Beta Admin", email: "beta-admin@example.com", password: "tennis-123", admin: true)
  end

  def sign_in(u) = post(session_path, params: { email: u.email, password: "tennis-123" })

  test "the welcome card shows once; Got it hides it for good" do
    sign_in(@me)
    get teams_path
    assert_select ".cr-beta-welcome", text: /Welcome to the Court Report beta/
    # No BETA tag by the logo (Tara, Nov 25 2026); Feedback in the left menu opens the popup.
    assert_select "button.cr-beta-pill", count: 0
    assert_select "#cr-sidebar button.cr-sb-feedback[popovertarget=cr-beta-pop]", text: /Feedback/
    assert_select ".cr-fb-fab", count: 0
    patch beta_welcomed_path
    assert @me.reload.beta_welcomed_at
    get teams_path
    assert_select ".cr-beta-welcome", count: 0
  end

  test "players can send feedback; only admins read it" do
    sign_in(@me)
    post feedback_path, params: { message: "Love the round robins!" }, headers: { "Referer" => "http://www.example.com/friendlies" }
    fb = Feedback.last
    assert_equal @me, fb.user
    assert_equal "/friendlies", fb.page
    assert @me.reload.beta_welcomed_at, "sending feedback also closes the welcome card"

    post feedback_path, params: { message: "  " }
    assert_equal 1, Feedback.count

    get admin_feedback_path
    assert_redirected_to root_path

    sign_in(@admin)
    get admin_feedback_path
    assert_select ".cr-fb-item", 1
    assert_match(/Love the round robins!/, response.body)
  end

  test "the public home page has no Beta tag; its feedback popup asks you to sign in" do
    get root_path
    assert_select "button.cr-beta-pill", count: 0
    assert_select "#cr-beta-pop textarea[name=message]", count: 0
    assert_select "#cr-beta-pop a[href=?]", login_path, text: "Sign in to send feedback"
  end

  test "signed-out visitors (spam bots) can't post feedback" do
    post feedback_path, params: { message: "Buy cheap stuff", name: "RobertMah" }
    assert_redirected_to login_path
    assert_equal 0, Feedback.count
  end

  test "Send anonymously keeps no account or name" do
    sign_in(@me)
    post feedback_path, params: { message: "Quiet idea", anonymous: "1", name: "Should not save" }
    fb = Feedback.last
    assert fb.anonymous?
    assert_nil fb.user_id
    assert_nil fb.name
    assert_equal "Anonymous", fb.from_label
    get teams_path
    assert_select "#cr-beta-pop input[type=checkbox][name=anonymous]"
  end

  test "an admin can delete a message; nobody else can" do
    fb = Feedback.create!(name: "RobertMah", message: "Hallo, ek wou jou prys ken.")
    sign_in(@me)
    delete admin_feedback_item_path(fb)
    assert Feedback.exists?(fb.id)

    sign_in(@admin)
    get admin_feedback_path
    assert_select "form[action=?] button", admin_feedback_item_path(fb), text: "Delete"
    delete admin_feedback_item_path(fb)
    assert_redirected_to admin_feedback_path
    assert_not Feedback.exists?(fb.id)
  end
end
