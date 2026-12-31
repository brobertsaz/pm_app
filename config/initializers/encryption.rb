# Keys for what is stored encrypted (Twilio's auth token), made from the app's own secret so there is no other one to keep
Rails.application.config.active_record.encryption.tap do |encryption|
  encryption.primary_key = Rails.application.key_generator.generate_key('active record primary key', 32).unpack1('H*')
  encryption.key_derivation_salt = Rails.application.key_generator.generate_key('active record salt', 32).unpack1('H*')
end
