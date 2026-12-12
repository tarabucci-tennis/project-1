class PasswordResetsController < ApplicationController
  rate_limit to: 5, within: 1.hour, only: :create,
             with: -> { redirect_to forgot_password_path, alert: "Too many reset requests. Please try again in an hour." }
  # GET /forgot-password — show the form
  def new
  end

  # POST /forgot-password — email a reset link. The link is NEVER shown on the page
  # (Tara, Nov 30 2026): it used to be, so anyone who typed someone else's email —
  # including the admin's — could reset that password and sign in as them.
  # Until email sending is set up on the server, a locked-out player asks the
  # site admin, who makes a link on the player's edit page (Site members → Edit).
  def create
    unless Turnstile.passed?(params["cf-turnstile-response"], request.remote_ip)
      return redirect_to forgot_password_path, alert: "Please finish the \"are you human?\" check, then try again."
    end

    user = User.find_by(email: params[:email].to_s.downcase.strip)

    if user&.email.present?
      token = user.generate_reset_token!
      begin
        PasswordResetMailer.reset_email(user, token).deliver_later
      rescue => e
        Rails.logger.warn "[password_reset] deliver_later failed: #{e.message}"
      end
    end

    # Same answer whether or not the email exists, so it reveals nothing.
    redirect_to login_path,
                notice: "If that email has an account, we've sent it a reset link. No email after a few minutes? " \
                        "Ask the Court Report admin to send you one."
  end

  # GET /reset-password/:token — show reset form
  def edit
    @user = User.find_by(reset_password_token: params[:token])

    unless @user&.reset_token_valid?
      redirect_to login_path, alert: "That reset link has expired. Please request a new one."
    end
  end

  # PATCH /reset-password/:token — save new password
  def update
    @user = User.find_by(reset_password_token: params[:token])

    unless @user&.reset_token_valid?
      redirect_to login_path, alert: "That reset link has expired."
      return
    end

    if params[:password].blank?
      flash.now[:alert] = "Password can't be blank."
      return render :edit, status: :unprocessable_entity
    end

    if params[:password].to_s.length < User::MIN_PASSWORD_LENGTH
      flash.now[:alert] = "Password must be at least #{User::MIN_PASSWORD_LENGTH} characters."
      return render :edit, status: :unprocessable_entity
    end

    @user.password = params[:password]
    @user.password_confirmation = params[:password_confirmation]

    if @user.save
      @user.clear_reset_token!
      session[:user_id] = @user.id
      @user.record_sign_in!
      redirect_to root_path, notice: "Password updated! You're signed in."
    else
      flash.now[:alert] = @user.errors.full_messages.join(", ")
      render :edit, status: :unprocessable_entity
    end
  end
end
