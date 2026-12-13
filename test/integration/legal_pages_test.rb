require "test_helper"

# Privacy Policy and Terms of Use (Dec 4 2026): public pages, linked from
# every footer and from the sign-up form.
class LegalPagesTest < ActionDispatch::IntegrationTest
  test "privacy and terms open without signing in" do
    get privacy_path
    assert_response :success
    assert_select "h1", "Privacy Policy"
    assert_select "a[href='mailto:hello@yourcourtreport.com']"

    get terms_path
    assert_response :success
    assert_select "h1", "Terms of Use"
  end

  # Tara, Dec 10 2026: providers by type only, and never the word "AI".
  test "public pages name no providers and never say AI" do
    [ privacy_path, terms_path, about_path ].each do |path|
      get path
      text = Nokogiri::HTML(response.body).at("main, body").text
      %w[DigitalOcean Cloudflare Anthropic Claude].each do |name|
        assert_not_includes text, name, "#{path} names #{name}"
      end
      assert_no_match(/\bAI\b/, text, "#{path} says AI")
    end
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

  # Tara, Dec 13 2026: every address the site shows is hello@, never tara@ or a gmail.
  test "public pages show only the hello@ address" do
    [ privacy_path, terms_path, about_path, root_path, login_path, signup_path ].each do |path|
      get path
      emails = response.body.scan(/[\w.+-]+@[\w-]+(?:\.[\w-]+)+/).uniq
      emails -= [ "hello@yourcourtreport.com", "you@example.com" ] # form placeholder
      assert_empty emails, "#{path} shows another address"
    end
    assert_includes ApplicationMailer.default[:from].call, "hello@yourcourtreport.com" unless ENV["SMTP_FROM"].present?
  end

  # Tara, Dec 13 2026 ("remove tara from all of the site"): stylesheets and scripts are
  # public (anyone can open them), so they must not carry her name or address.
  test "public asset files never name the owner" do
    files = Dir[Rails.root.join("app/assets/**/*.{css,js}"), Rails.root.join("app/javascript/**/*.js"),
                Rails.root.join("public/**/*.{html,css,js,txt,json,webmanifest}")]
    files.each do |f|
      text = File.read(f, encoding: "utf-8")
      assert_no_match(/\bTara\b|Bucci|tara@/i, text, "#{f} names the owner")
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
