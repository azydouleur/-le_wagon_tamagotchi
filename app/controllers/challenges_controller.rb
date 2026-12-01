class ChallengesController < ApplicationController
  # Every action works on a challenge owned by the logged-in user,
  # so a player can never open someone else's quiz.
  before_action :set_challenge, only: [:show]

  # POST /challenges
  # Builds a challenge from the quiz bank: QuizSelector picks the category and the
  # questions (unseen ones first, then failed ones), ChallengeBuilder saves them.
  def create
    @challenge = ChallengeBuilder.next_for(user: current_user, level: quiz_level)

    if @challenge
      redirect_to challenge_path(@challenge)
    else
      redirect_to root_path, alert: "Could not start a challenge. Please try again."
    end
  rescue ChallengeBuilder::Error, ActiveRecord::RecordInvalid
    redirect_to root_path, alert: "Could not start a challenge. Please try again."
  end

  # GET /challenges/:id
  # Shows the first unanswered question, or the results once every question is answered.
  # The quiz logic lives in the Challenge model (current_question, completed?, score).
  def show
    @questions = @challenge.questions.order(:id).includes(:answers)
    @current_question = @challenge.current_question
    @completed = @challenge.completed?
    return unless @completed

    # One boolean per question, in order: true = correct, false = wrong
    correct_question_ids = @challenge.correct_answers.pluck("answers.question_id")
    @results = @questions.map { |question| correct_question_ids.include?(question.id) }
    @score = @challenge.score
  end

  private

  def set_challenge
    @challenge = current_user.challenges.find(params[:id])
  end

  # The quiz bank only has levels 1 to 3.
  # TODO: confirm the mapping with user.level with the gamification developer.
  def quiz_level
    current_user.level.to_i.clamp(Challenge::LEVELS.min, Challenge::LEVELS.max)
  end
end
