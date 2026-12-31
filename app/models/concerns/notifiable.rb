# What someone wants to hear about, and how. Each way has a column of events, like email_about.
module Notifiable
  extend ActiveSupport::Concern

  EVENTS = {
    'assigned' => 'Someone puts me on a card',
    'mention' => 'Someone mentions me in a comment',
    'comment' => 'Someone comments on a card I’m on',
    'due' => 'Something of mine is due today'
  }.freeze
  CHANNELS = %w[email text slack].freeze
  # On the day itself, once they're likely to be up. Later than this it is old news.
  DUE_HOURS = (8..11)

  included do
    normalizes :email_about, :text_about, :slack_about, with: ->(events) { events & EVENTS.keys }

    scope :hearing_what_is_due, -> {
      left_joins(:phone).where("'due' = ANY(users.email_about) OR 'due' = ANY(users.slack_about) OR ('due' = ANY(users.text_about) AND phones.confirmed_at IS NOT NULL)")
    }
  end

  # The ways that would reach them now
  def open_channels
    { 'email' => MailService.current, 'text' => TextService.current && phone&.confirmed?, 'slack' => SlackService.current }.compact_blank.keys
  end

  def hears?(channel, *events) = self[:"#{channel}_about"].intersect?(events.map(&:to_s))

  # One message, for any of these events they asked about. A text says it all in one line; the others link to the card.
  def notify(*events, text:, subject:, body:, card: nil)
    ways = open_channels.select { |channel| hears?(channel, *events) }
    phone.tell(text) if ways.include?('text')
    NoticeEmailJob.perform_later(self, subject, body, card) if ways.include?('email')
    SlackNoticeJob.perform_later(self, body, card) if ways.include?('slack')
  end

  # Once a day, however often it is called
  def notify_due
    now = Time.current.in_time_zone(time_zone.presence || Time.zone)
    today = now.to_date
    return unless DUE_HOURS.cover?(now.hour)
    return unless User.where(id:).where('due_notified_on IS DISTINCT FROM ?', today).update_all(due_notified_on: today) == 1

    titles = due_on(today)
    return if titles.empty?

    named = titles.first(3).map { |title| title.truncate(50, omission: '...') }.join(', ')
    more = titles.size > 3 ? " and #{titles.size - 3} more" : ''
    notify(:due, text: "Due today: #{named}#{more}. #{Rails.configuration.x.url}".strip,
                 subject: titles.one? ? "Due today: #{titles.first}" : "#{titles.size} things are due today",
                 body: "Due today:\n\n#{titles.map { |title| "- #{title}" }.join("\n")}")
  end

  private

  def due_on(day)
    cards = own_cards
    cards.due.where(due_on: day).pluck(:title) + ChecklistItem.due.where(due_on: day, card_id: cards.select(:id)).pluck(:title)
  end
end
