class AssignedTextJob < ActiveJob::Base
  discard_on ActiveJob::DeserializationError # they were taken off the card again

  def perform(assignment, by)
    assignment.user.phone&.tell(:assigned, "#{by} put you on #{assignment.card.mention}")
  end
end
