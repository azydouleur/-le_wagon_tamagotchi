class UserAnswersController < ApplicationController
  XP_PER_CORRECT_ANSWER = 10

  # POST /challenges/:challenge_id/user_answers
  # Validates one answer before showing its feedback.
  def create
    @challenge = current_user.challenges.find(params[:challenge_id])

    # Only accept an answer that belongs to a question of THIS challenge
    answer = Answer.where(question_id: @challenge.questions.select(:id))
                   .find_by(id: params.dig(:user_answer, :answer_id))

    if answer.nil?
      redirect_to challenge_path(@challenge), alert: "Please choose an answer."
      return
    end

    saved = false
    completed = false
    user_answer = nil

    # with_lock opens a transaction and locks the user row, so two simultaneous
    # clicks cannot both be saved or award quiz progress twice.
    current_user.with_lock do
      user_answer = current_user.user_answers.build(answer: answer)
      saved = user_answer.save
      # XP only for a first success on a question (UserAnswer#xp_eligible?)
      current_user.increment!(:xp, XP_PER_CORRECT_ANSWER) if saved && user_answer.xp_eligible?
      # The level only changes when a correct answer is saved
      LevelProgress.new(current_user).sync! if saved && user_answer.correct?
      completed = saved && @challenge.completed?
      if completed
        TamagotchiSatisfaction.new(current_user).reward_completion!(@challenge, at: user_answer.created_at)
      end
    end

    if saved
      # Read once by challenges#show to display the colored answer
      flash[:answered_id] = user_answer.id
      flash[:quiz_completed_id] = @challenge.id if completed
      redirect_to challenge_path(@challenge)
    else
      redirect_to challenge_path(@challenge), alert: "This question was already answered."
    end
  end
end
