class AccessTokensController < ApplicationController
  # Shown straight away, not after a redirect, so the token is never stored anywhere on the way
  def create
    access_token = current_user.access_tokens.new(params.expect(access_token: [:name]))
    response.headers['Cache-Control'] = 'no-store'
    show_settings(access_token:, status: access_token.save ? :created : :unprocessable_content)
  end

  def destroy
    current_user.access_tokens.find(params[:id]).destroy!
    redirect_to settings_path, notice: 'Removed. That token no longer works.'
  end
end
