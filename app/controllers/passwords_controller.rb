# Forgotten passwords, once the server can send email
class PasswordsController < Devise::PasswordsController
  before_action(only: %i[new create]) { redirect_to new_user_session_path unless MailService.current }

  TOO_MANY = -> { redirect_to new_user_password_path, alert: 'That’s a lot of tries. Wait an hour, then try again.' }
  rate_limit to: 10, within: 1.hour, only: :create, with: TOO_MANY
  # Each one lands in somebody's inbox
  rate_limit to: 3, within: 1.hour, by: -> { params.dig(:user, :email).to_s.strip.downcase }, name: 'address', only: :create, with: TOO_MANY
end
