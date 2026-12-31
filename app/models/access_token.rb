# Lets an AI tool read what its owner can see. Only a hash is kept, so the token itself can be shown just once.
class AccessToken < ApplicationRecord
  MAX_NAME = 60

  belongs_to :user

  attr_reader :secret # only on the one just made

  normalizes :name, with: ->(name) { name.squish }
  validates :name, presence: true, length: { maximum: MAX_NAME }

  before_create do
    @secret = "wobble_#{SecureRandom.urlsafe_base64(32)}"
    self.digest = self.class.digest(@secret)
  end

  # The token is long and random, so a fast hash is enough
  def self.digest(secret) = Digest::SHA256.hexdigest(secret)

  def self.use(secret)
    find_by(digest: digest(secret))&.tap do |token|
      token.update_columns(last_used_at: Time.current) unless token.last_used_at&.after?(1.minute.ago)
    end
  end
end
