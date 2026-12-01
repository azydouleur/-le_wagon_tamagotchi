class UserAnswer < ApplicationRecord
  belongs_to :answer
  belongs_to :user

  has_one :question, through: :answer

  validate :answer_belongs_to_user_challenge, on: :create
  validate :one_answer_per_question, on: :create
  validate :cannot_be_modified, on: :update

  # Correction is computed by Ruby from the stored score (1 = correct, 0 = wrong)
  def correct?
    answer.score == 1
  end

  private

  # A player can only answer questions of a challenge they own
  def answer_belongs_to_user_challenge
    return if answer.nil? || user.nil?

    unless answer.question.challenge.user_id == user_id
      errors.add(:base, "This question does not belong to your challenge")
    end
  end

  # user_answers has no question_id column, so we go through answers
  def one_answer_per_question
    return if answer.nil? || user.nil?

    already_answered = UserAnswer.joins(:answer)
                                 .where(user_id: user_id, answers: { question_id: answer.question_id })
                                 .exists?

    errors.add(:base, "This question has already been answered") if already_answered
  end

  # A validated answer is final
  def cannot_be_modified
    errors.add(:base, "A validated answer cannot be modified")
  end
end
