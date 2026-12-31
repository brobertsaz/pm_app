class AssignedJob < ActiveJob::Base
  discard_on ActiveJob::DeserializationError # they were taken off the card again

  def perform(assignment, by)
    card = assignment.card
    assignment.user.notify(:assigned, card:, text: "#{by} put you on #{card.mention}",
                                      subject: "#{by} put you on “#{card.title}”", body: "#{by} put you on “#{card.title}”, on the board #{card.board.name}.")
  end
end
