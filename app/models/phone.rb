# Where someone gets texts, once they've shown the number is theirs
class Phone < ApplicationRecord
  CODE_LASTS = 10.minutes
  TRIES = 5

  belongs_to :user

  # Ten digits are taken to be a number in the US or Canada
  def self.tidy(number)
    digits = number.to_s.gsub(/[\s().-]/, '')
    digits.match?(/\A1?[2-9]\d{9}\z/) ? "+1#{digits.last(10)}" : digits
  end

  normalizes :number, with: ->(number) { tidy(number) }
  validates :number, format: { with: /\A\+[1-9]\d{7,14}\z/, message: 'needs its country code, like +44 7700 900123' }

  def confirmed? = confirmed_at.present?

  def send_code!
    code = format('%06d', SecureRandom.random_number(1_000_000))
    TextService.current.text(number, "#{code} is your #{ApplicationController::NAME} code. Reply STOP to any of our texts to end them.")
    update!(code_digest: digest(code), code_sent_at: Time.current, code_tries: 0, confirmed_at: nil)
  end

  # Counts the try before looking, so asking many times at once doesn't help
  def confirm!(code)
    open = Phone.where(id:, code_sent_at: CODE_LASTS.ago.., code_tries: ...TRIES).where.not(code_digest: nil)
    return false unless open.update_all('code_tries = code_tries + 1') == 1
    return false unless ActiveSupport::SecurityUtils.secure_compare(digest(code.to_s.gsub(/\D/, '')), reload.code_digest.to_s)

    update!(confirmed_at: Time.current, code_digest: nil)
  end

  def tell(body)
    TextJob.perform_later(self, body) if confirmed? && TextService.current
  end

  private

  def digest(code) = OpenSSL::HMAC.hexdigest('SHA256', Rails.application.secret_key_base, "phone #{id} #{code}")
end
