class UsersController < ApplicationController
  before_action :require_admin

  def index
    @users = User.order(:name)
  end

  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)
    if @user.save
      redirect_to users_path, notice: "#{@user.name} was added."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @user = User.find(params[:id])
  end

  def update
    @user = User.find(params[:id])
    if @user.update(user_params)
      back = params[:return_to] == "members" ? admin_members_path : users_path
      redirect_to back, notice: "#{@user.name.truncate(40)} was updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # POST /users/:id/reset_link — admin makes a password reset link to text to a
  # locked-out player (the forgot-password page no longer shows one, Nov 30 2026).
  def reset_link
    user = User.find(params[:id])
    if user.email.blank?
      return redirect_to edit_user_path(user, return_to: params[:return_to]), alert: "Add an email for #{user.name} first."
    end
    token = user.generate_reset_token!
    flash[:reset_link] = edit_password_reset_url(token: token, host: request.host,
                                                 protocol: request.protocol.sub(%r{://\z}, ""))
    redirect_to edit_user_path(user, return_to: params[:return_to])
  end

  def destroy
    user = User.find(params[:id])
    user.destroy
    back = params[:return_to] == "members" ? admin_members_path : users_path
    redirect_to back, notice: "#{user.name.truncate(40)} was removed."
  end

  private

  def user_params
    params.expect(user: [ :name, :email, :admin, :tennislink_person_id, :ntrp_rating, :ntrp_rating_date ])
  end
end
