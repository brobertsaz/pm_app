# What someone hears about, and how
class NotificationsController < ApplicationController
  # A way that can't reach them yet has no boxes to tick, so it keeps what was chosen before
  def update
    chosen = params.expect(notify: Notifiable::CHANNELS.to_h { |channel| [channel.to_sym, []] })
    changes = chosen.slice(*current_user.open_channels).to_h.transform_keys { |channel| "#{channel}_about" }
    current_user.update!(**changes.symbolize_keys, time_zone: Time.zone.tzinfo.name)
    redirect_to settings_path, notice: 'Saved.'
  end
end
