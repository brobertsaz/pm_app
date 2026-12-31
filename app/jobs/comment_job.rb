# Tells everyone else on the card, and whoever the comment names
class CommentJob < ActiveJob::Base
  discard_on ActiveJob::DeserializationError # it was deleted

  def perform(comment)
    card = comment.card
    named = comment.mentioned
    (card.people.includes(:phone).to_a | named).without(comment.user).each do |person|
      events = [(:mention if named.include?(person)), (:comment if card.people.include?(person))].compact
      did = events.first == :mention ? 'mentioned you' : 'commented'
      person.notify(*events, card:, text: "#{comment.author} #{"#{did} " if events.first == :mention}on #{card.mention(says: comment.body)}",
                             subject: "#{comment.author} #{did} on “#{card.title}”", body: "#{comment.author} #{did} on “#{card.title}”, on the board #{card.board.name}:\n\n#{comment.body}")
    end
  end
end
