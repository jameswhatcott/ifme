# app/mailers/two_factor_mailer.rb
class TwoFactorMailer < ApplicationMailer
    def send_code(user, code)
      @user = user
      @code = code
      @expires_at = user.two_factor_code_expires_at
      
      mail(
        to: @user.email,
        subject: I18n.t('two_factor.mailer.code_subject')
      )
    end
  end