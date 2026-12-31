# Tells everyone else on the card
class CommentTextJob < ActiveJob::Base
  discard_on ActiveJob::DeserializationError # it was deleted

  def perform(comment)
    comment.card.people.where.not(id: comment.user_id).includes(:phone).each do |person|
      person.phone&.tell(:comment, "#{comment.author} on #{comment.card.mention(says: comment.body)}")
    end
  end
end
