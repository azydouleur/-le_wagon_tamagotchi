class ChallengesController < ApplicationController
  # Categories a random challenge can be drawn from (to be confirmed with the team)
  CATEGORIES = %w[Ruby Rails SQL JavaScript].freeze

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

    user_answers_by_question = @user_answers.index_by { |user_answer| user_answer.answer.question_id }
    @current_question = @questions.find { |question| !user_answers_by_question.key?(question.id) }

    @completed = @questions.any? && @current_question.nil?
    return unless @completed

    # One boolean per question, in order: true = correct, false = wrong
    @results = @questions.map { |question| user_answers_by_question[question.id].correct? }
    @score = @results.count(true)
  end

  private

  def set_challenge
    @challenge = current_user.challenges.find(params[:id])
  end
end
