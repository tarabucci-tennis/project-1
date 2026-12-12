require "test_helper"

# The forgot-password page used to SHOW the reset link to whoever typed an email,
# so anyone could take over any account, including the admin's (found Nov 30 2026).
class PasswordResetSecurityTest < ActionDispatch::IntegrationTest
  setup do
    @victim = User.create!(name: "Victim Admin", email: "victim@example.com", password: "tennis-123", admin: true)
    @admin = User.create!(name: "Site Admin", email: "boss@example.com", password: "tennis-123", admin: true)
    @player = User.create!(name: "Pla Yer", email: "player-reset@example.com", password: "tennis-123")
  end

  def sign_in(u) = post(session_path, params: { email: u.email, password: "tennis-123" })

  test "a stranger asking for someone's reset never sees the link" do
    post forgot_password_path, params: { email: "victim@example.com" }
    follow_redirect!
    token = @victim.reload.reset_password_token
    assert token.present?, "a token is still made for the email"
    assert_no_match(token, response.body)
    assert_no_match(%r{/reset-password/}, response.body)
    assert_match(/If that email has an account/, response.body)
  end

  test "unknown and known emails get the same answer" do
    post forgot_password_path, params: { email: "nobody@example.com" }
    follow_redirect!
    first = flash[:notice]
    post forgot_password_path, params: { email: "victim@example.com" }
    follow_redirect!
    assert_equal first, flash[:notice]
  end

  test "an admin can make a reset link to text a player; others can't" do
    sign_in(@player)
    post reset_link_user_path(@victim)
    assert_nil @victim.reload.reset_password_token

    sign_in(@admin)
    post reset_link_user_path(@player)
    follow_redirect!
    token = @player.reload.reset_password_token
    assert_select "input.cr-reset-admin-link[value*=?]", token
    patch reset_password_path(token: token), params: { password: "newpass123", password_confirmation: "newpass123" }
    assert @player.reload.authenticate("newpass123")
  end

  test "new passwords need at least 8 characters, and the boxes let browsers suggest one" do
    sign_in(@admin)
    post reset_link_user_path(@player)
    token = @player.reload.reset_password_token
    get edit_password_reset_path(token: token)
    assert_select "input[type=password][autocomplete='new-password']", minimum: 1
    patch reset_password_path(token: token), params: { password: "short12", password_confirmation: "short12" }
    assert_response :unprocessable_entity
    assert_match "at least 8 characters", response.body
    assert_not @player.reload.authenticate("short12")
  end
end
