# app/controllers/two_factor_controller.rb
class TwoFactorController < ApplicationController
  # Remove authenticate_user! for verify and resend actions
  before_action :authenticate_user!, only: [:enable, :disable]
  before_action :ensure_two_factor_enabled, only: [:verify, :resend]
  before_action :load_pending_user, only: [:verify, :resend]
  
  def verify
    if @pending_user&.verify_two_factor_code?(params[:code])
      # Sign in the user
      sign_in(@pending_user)
      session[:two_factor_verified] = true
      session.delete(:pending_two_factor_user_id)
      redirect_to after_two_factor_path
    else
      flash.now[:alert] = I18n.t('two_factor.verify.invalid_code')
      render :verify
    end
  end
  
  def resend
    if @pending_user&.two_factor_locked?
      flash[:alert] = I18n.t('two_factor.resend.locked')
    else
      code = @pending_user.generate_two_factor_code!
      TwoFactorMailer.send_code(@pending_user, code).deliver_now
      flash[:notice] = I18n.t('two_factor.resend.sent')
    end
    
    redirect_to two_factor_verify_path
  end
  
  def enable
    if current_user.two_factor_enabled?
      flash[:notice] = I18n.t('two_factor.already_enabled')
    else
      current_user.enable_two_factor!
      flash[:notice] = I18n.t('two_factor.enabled')
    end
    
    redirect_to profile_index_path
  end
  
  def disable
    current_user.disable_two_factor!
    flash[:notice] = I18n.t('two_factor.disabled')
    redirect_to profile_index_path
  end
  
  private
  
  def load_pending_user
    user_id = session[:pending_two_factor_user_id]
    @pending_user = User.find_by(id: user_id) if user_id
    
    unless @pending_user
      redirect_to new_user_session_path, alert: I18n.t('two_factor.session_expired')
    end
  end
  
  def ensure_two_factor_enabled
    user = @pending_user || current_user
    unless user&.two_factor_enabled?
      redirect_to root_path, alert: I18n.t('two_factor.not_enabled')
    end
  end
  
  def after_two_factor_path
    stored_location_for(:user) || root_path
  end
end