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
  # Shows the first unanswered question, or the results once every question is answered.
  def show
    @questions = @challenge.questions.order(:id).includes(:answers)

    @user_answers = current_user.user_answers
                                .joins(:answer)
                                .where(answers: { question_id: @questions.map(&:id) })
                                .includes(:answer)

    answered_question_ids = @user_answers.map { |user_answer| user_answer.answer.question_id }
    @current_question = @questions.find { |question| !answered_question_ids.include?(question.id) }

    @completed = @questions.any? && @current_question.nil?
    @score = @user_answers.count(&:correct?) if @completed
  end

  private

  def set_challenge
    @challenge = current_user.challenges.find(params[:id])
  end
end
