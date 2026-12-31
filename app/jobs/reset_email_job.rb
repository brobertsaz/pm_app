# The link is made here rather than handed over, so it is never written to the jobs table
class ResetEmailJob < EmailJob
  def perform(user) = user.email_reset_link
end
