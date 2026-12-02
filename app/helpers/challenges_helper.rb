module ChallengesHelper
  # Returns the player's unfinished challenge, or nil. Used to decide whether to show "Resume".
  def resumable_challenge
    ResumableChallenge.for(current_user) if user_signed_in?
  end
end
