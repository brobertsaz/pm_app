# Tells everyone else on the card
class CommentJob < ActiveJob::Base
  discard_on ActiveJob::DeserializationError # it was deleted

  def perform(comment)
    card = comment.card
    card.people.where.not(id: comment.user_id).includes(:phone).each do |person|
      person.notify(:comment, card:, text: "#{comment.author} on #{card.mention(says: comment.body)}",
                              subject: "#{comment.author} commented on “#{card.title}”", body: "#{comment.author} on “#{card.title}”, on the board #{card.board.name}:\n\n#{comment.body}")
    end
  end
end
