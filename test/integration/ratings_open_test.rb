require "test_helper"

# Ratings were admin-only from Oct 16 2026; Tara opened them to every signed-in
# member on Dec 13 2026 ("Open the Ratings pages to all").
class RatingsOpenTest < ActionDispatch::IntegrationTest
  setup do
    @player = User.create!(name: "Rating Player", email: "rating-player@example.com", password: "tennis-123")
    @admin = User.create!(name: "Rating Admin", email: "rating-admin@example.com", password: "tennis-123", admin: true)
  end

  def sign_in(user)
    post session_path, params: { email: user.email, password: "tennis-123" }
  end

  test "signed-in players can open the Ratings pages and see the button" do
    sign_in(@player)
    get ratings_path
    assert_response :success
    get teams_path
    assert_select "a[href=?]", ratings_path
  end

  test "uploading stays a captain option" do
    sign_in(@player)
    get ratings_upload_path
    assert_redirected_to ratings_path
  end

  test "signed-out visitors can't open them" do
    get ratings_path
    assert_response :redirect
    assert_not_equal ratings_path, URI(response.location).path
  end

  test "admins still can" do
    sign_in(@admin)
    get ratings_path
    assert_response :success
  end
end
