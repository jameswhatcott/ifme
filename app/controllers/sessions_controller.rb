# frozen_string_literal: true

class SessionsController < Devise::SessionsController
  prepend_before_action :check_recaptcha, only: [:create]
  before_action :set_recaptcha, only: [:new]
  prepend_before_action :invalidate_all_sessions, only: [:destroy]

  def new
    super
  end

  def create
    user = User.find_by(email: sign_in_params[:email])
    
    if user&.valid_password?(sign_in_params[:password])
      if user.two_factor_enabled?
        # Generate and send 2FA code
        code = user.generate_two_factor_code!
        TwoFactorMailer.send_code(user, code).deliver_now
        
        # Store user ID in session for 2FA verification
        session[:pending_two_factor_user_id] = user.id
        
        redirect_to two_factor_verify_path, notice: I18n.t('two_factor.code_sent')
      else
        # Normal login without 2FA
        super
        set_user_locale if user_signed_in?
      end
    else
      super
    end
  end

  def destroy
    super
  end

  private

  def set_user_locale
    current_user.update(locale: cookies[:locale]) unless default_locale?
  end

  def default_locale?
    cookies[:locale].eql?(I18n.default_locale)
  end

  def check_recaptcha
    if recaptcha_required_for_user? && !verify_recaptcha
      self.resource = resource_class.new sign_in_params
      redirect_to new_session_path(resource_name, recaptcha: true)
    else
      cookies.delete(:login_recaptcha)
    end
  end

  def set_recaptcha
    return unless show_recaptcha?

    @display_recaptcha = true
    cookies.permanent[:login_recaptcha] = true
  end

  def show_recaptcha?
    RecaptchaService.recaptcha_configured? &&
      (cookies[:login_recaptcha] ||
      params[:recaptcha] ||
      recaptcha_required_for_user?)
  end

  def recaptcha_required_for_user?
    user = User.find_by(email: sign_in_params[:email])
    return false if user.nil?

    RecaptchaService.new(user).recaptcha_required_for_login?
  end

  def invalidate_all_sessions
    current_user.invalidate_all_sessions!
  end
end
