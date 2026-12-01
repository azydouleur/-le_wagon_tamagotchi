class ChallengesController < ApplicationController
  # Every action works on a challenge owned by the logged-in user,
  # so a player can never open someone else's quiz.
  before_action :set_challenge, only: [:show]

  # POST /challenges
  # Starts a challenge in a random category (no category selection screen).
  def create
    @challenge = current_user.challenges.build(
      category: CATEGORIES.sample,
      level: current_user.level
    )

    if @challenge.save
      redirect_to challenge_path(@challenge)
    else
      redirect_to root_path, alert: "Could not start a challenge. Please try again."
    end
  end

  # GET /challenges/:id
  # Shows the current question, or the final result once all 5 questions are answered.
  def show
  end

  private

  def set_challenge
    @challenge = current_user.challenges.find(params[:id])
  end
end
