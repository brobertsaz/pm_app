class WaitlistEntry < ApplicationRecord
  normalizes :email, with: ->(email) { email.strip.downcase }
  validates :email, length: { maximum: 254 }, format: { with: /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/ }
end
