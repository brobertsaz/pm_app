# Where someone gets texts, once they've shown the number is theirs, and what about
class Phone < ApplicationRecord
  CODE_LASTS = 10.minutes
  TRIES = 5
  # On the day itself, once they're likely to be up. Later than this it is old news.
  DUE_HOURS = (8..11)

  belongs_to :user

  # Ten digits are taken to be a number in the US or Canada
  def self.tidy(number)
    digits = number.to_s.gsub(/[\s().-]/, '')
    digits.match?(/\A1?[2-9]\d{9}\z/) ? "+1#{digits.last(10)}" : digits
  end

  normalizes :number, with: ->(number) { tidy(number) }
  validates :number, format: { with: /\A\+[1-9]\d{7,14}\z/, message: 'needs its country code, like +44 7700 900123' }

  scope :confirmed, -> { where.not(confirmed_at: nil) }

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

  # about: :assigned, :comment or :due
  def tell(about, body)
    TextJob.perform_later(self, body) if confirmed? && self[:"on_#{about}"] && TextService.current
  end

  # Once a day, however often it is called
  def tell_due
    now = Time.current.in_time_zone(time_zone.presence || Time.zone)
    today = now.to_date
    return unless DUE_HOURS.cover?(now.hour)
    return unless Phone.where(id:).where('due_sent_on IS DISTINCT FROM ?', today).update_all(due_sent_on: today) == 1

    titles = due_on(today)
    return if titles.empty?

    named = titles.first(3).map { |title| title.truncate(50, omission: '...') }.join(', ')
    more = titles.size > 3 ? " and #{titles.size - 3} more" : ''
    tell(:due, "Due today: #{named}#{more}. #{Rails.configuration.x.url}".strip)
  end

  private

  def digest(code) = OpenSSL::HMAC.hexdigest('SHA256', Rails.application.secret_key_base, "phone #{id} #{code}")

  def due_on(day)
    cards = user.own_cards
    cards.due.where(due_on: day).pluck(:title) + ChecklistItem.due.where(due_on: day, card_id: cards.select(:id)).pluck(:title)
  end
end
