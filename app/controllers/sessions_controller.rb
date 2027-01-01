class SessionsController < Devise::SessionsController
  TOO_MANY = -> { redirect_to new_user_session_path, alert: 'That’s a lot of tries. Wait an hour, then try again.' }
  rate_limit to: 30, within: 1.hour, only: :create, with: TOO_MANY
  # For guesses spread over many computers. Someone could use this up to keep a person out, but a reset link still lets them in.
  rate_limit to: 30, within: 1.hour, by: -> { params.dig(:user, :email).to_s.strip.downcase }, name: 'address', only: :create, with: TOO_MANY
end
