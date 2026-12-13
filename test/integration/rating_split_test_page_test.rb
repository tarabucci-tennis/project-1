require "test_helper"

class RatingSplitTestPageTest < ActionDispatch::IntegrationTest
  setup do
    @admin = User.create!(name: "Ada Admin", email: "split-admin@example.com", password: "tennis-123", admin: true)
    @player = User.create!(name: "Pat Player", email: "split-player@example.com", password: "tennis-123")
  end

  test "admins see group A only; group B stays hidden until revealed" do
    post session_path, params: { email: @admin.email, password: "tennis-123" }
    get admin_rating_test_path
    assert_response :success
    assert_select "h2", text: /Group A/
    assert_select "h2", text: /Group B/, count: 0
    assert_select "td", text: "Danielle Salsbury", count: 0

    get admin_rating_test_path(reveal: "group-b")
    assert_select "h2", text: /Group B/
    assert_select "td", text: "Danielle Salsbury"
  end

  test "settings can be tried from the address bar" do
    post session_path, params: { email: @admin.email, password: "tennis-123" }
    get admin_rating_test_path(sensitivity: "1.5")
    assert_response :success
    assert_match "sensitivity <strong>1.5</strong>", response.body
  end

  test "players can't open it" do
    post session_path, params: { email: @player.email, password: "tennis-123" }
    get admin_rating_test_path
    assert_response :redirect
  end
end
