# Finds the challenge a player can resume: their latest one, if a question
# is still unanswered. Starting a new challenge therefore replaces the old one.
class ResumableChallenge
  def self.for(user)
    challenge = user.challenges.order(:id).last
    challenge if challenge&.current_question
  end
end
