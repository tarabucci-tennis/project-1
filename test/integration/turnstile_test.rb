require "test_helper"

# Cloudflare "are you human?" check on sign-up and forgot-password (Nov 30 2026).
class TurnstileTest < ActionDispatch::IntegrationTest
  def with_keys
    old = ENV.values_at("TURNSTILE_SITE_KEY", "TURNSTILE_SECRET_KEY")
    ENV["TURNSTILE_SITE_KEY"] = "1x00000000000000000000AA"
    ENV["TURNSTILE_SECRET_KEY"] = "1x0000000000000000000000000000000AA"
    yield
  ensure
    ENV["TURNSTILE_SITE_KEY"], ENV["TURNSTILE_SECRET_KEY"] = old
  end

  # Swap one class method for the length of a block (minitest 6 has no stub).
  def swap(obj, name, impl)
    orig = obj.method(name)
    obj.define_singleton_method(name, impl)
    yield
  ensure
    obj.define_singleton_method(name, orig)
  end

  def sign_up(email)
    get signup_path
    started = css_select("input[name=form_started]").first["value"]
    travel 10.seconds do
      post signup_path, params: { name: "Real Person", email: email, password: "tennis-123",
                                  password_confirmation: "tennis-123", form_started: started,
                                  "cf-turnstile-response" => "token" }
    end
  end

  test "no keys on the server: no widget and sign-up works as before" do
    get signup_path
    assert_select ".cf-turnstile", count: 0
    assert_difference("User.count", 1) { sign_up("plain@example.com") }
  end

  test "with keys: the widget shows on sign-up and forgot-password" do
    with_keys do
      get signup_path
      assert_select ".cf-turnstile[data-sitekey=?]", "1x00000000000000000000AA"
      get forgot_password_path
      assert_select ".cf-turnstile"
    end
  end

  test "with keys: failing the check blocks sign-up; passing it lets you in" do
    with_keys do
      swap(Turnstile, :passed?, ->(*) { false }) do
        assert_no_difference("User.count") { sign_up("bot@example.com") }
        assert_match(/are you human/, response.body)
      end
      swap(Turnstile, :passed?, ->(*) { true }) do
        assert_difference("User.count", 1) { sign_up("human@example.com") }
      end
    end
  end

  test "with keys: failing the check on forgot-password makes no reset token" do
    u = User.create!(name: "Res Et", email: "reset-ts@example.com", password: "tennis-123")
    with_keys do
      swap(Turnstile, :passed?, ->(*) { false }) do
        post forgot_password_path, params: { email: u.email }
        assert_redirected_to forgot_password_path
      end
    end
    assert_nil u.reload.reset_password_token
  end

  test "Cloudflare unreachable: let the person through rather than lock them out" do
    with_keys do
      swap(Net::HTTP, :start, ->(*, **) { raise Net::OpenTimeout }) do
        assert Turnstile.passed?("token", "1.2.3.4")
      end
      assert_not Turnstile.passed?("", "1.2.3.4"), "no token at all = not passed"
    end
  end
end
