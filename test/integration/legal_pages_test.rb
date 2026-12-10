require "test_helper"

# Privacy Policy and Terms of Use (Dec 4 2026): public pages, linked from
# every footer and from the sign-up form.
class LegalPagesTest < ActionDispatch::IntegrationTest
  test "privacy and terms open without signing in" do
    get privacy_path
    assert_response :success
    assert_select "h1", "Privacy Policy"
    assert_select "a[href='mailto:tara@yourcourtreport.com']"

    get terms_path
    assert_response :success
    assert_select "h1", "Terms of Use"
  end

  test "signed-out footer, sign-in, sign-up and home pages link both" do
    [ signup_path, login_path, root_path, privacy_path ].each do |path|
      get path
      assert_select "a[href='#{privacy_path}']", { minimum: 1 }, "#{path} should link Privacy"
      assert_select "a[href='#{terms_path}']", { minimum: 1 }, "#{path} should link Terms"
      assert_not_includes response.body, "Tara Bucci", "#{path} should not show the founder's name (Tara, Dec 10 2026)"
    end
  end

  test "about page is public, first name only, linked from footers" do
    get about_path
    assert_response :success
    assert_select "h1", "About Your Court Report"
    assert_includes response.body, "I'm Tara"
    assert_not_includes response.body, "Bucci"
    [ login_path, root_path, privacy_path ].each do |path|
      get path
      assert_select "a[href='#{about_path}']", { minimum: 1 }, "#{path} should link About"
    end
  end

  test "signed-in footer links both" do
    user = User.create!(name: "Lee Legal", email: "legal@example.com", password: "tennis-123")
    post session_path, params: { email: user.email, password: "tennis-123" }
    get teams_path
    assert_select ".cr-app-footer a[href='#{privacy_path}']"
    assert_select ".cr-app-footer a[href='#{terms_path}']"
  end
end
