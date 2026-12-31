# Be sure to restart your server when you modify this file.

# Configure sensitive parameters which will be filtered from the log file.
Rails.application.config.filter_parameters += [:email, :password, :token, :trello_key, :account_sid, :number, :code]
