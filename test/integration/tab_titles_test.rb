require "test_helper"

# Every browser-tab title names the site as "Your Court Report" (Tara, Dec 12 2026).
class TabTitlesTest < ActionDispatch::IntegrationTest
  test "sign-in, sign-up and forgot-password tabs say Your Court Report" do
    { "/login" => "Your Court Report — All Your Tennis Teams, One App",
      "/signup" => "Sign Up — Your Court Report",
      "/forgot-password" => "Forgot Password — Your Court Report" }.each do |path, title|
      get path
      assert_response :success
      assert_select "title", text: title
    end
  end

  test "no view sets a tab title with a bare Court Report" do
    bad = Dir[Rails.root.join("app/views/**/*.erb")].flat_map do |file|
      File.readlines(file).each_with_index.filter_map do |line, i|
        next unless line.match?(/content_for ?\(?:title|<title>/)
        "#{file}:#{i + 1}" if line.match?(/(?<!Your )Court Report/)
      end
    end
    assert_empty bad, "Titles missing \"Your\":\n#{bad.join("\n")}"
  end
end
