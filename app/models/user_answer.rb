class UserAnswer < ApplicationRecord
  belongs_to :answer
  belongs_to :user

  validate :answer_belongs_to_a_challenge_of_the_user
  validate :question_not_already_answered, on: :create
  # A validated answer can never be changed afterwards.
  validate :answer_unchanged, on: :update

  private

  def answer_belongs_to_a_challenge_of_the_user
    return if answer.nil? || user.nil?
    return if answer.question.challenge.user_id == user_id

    errors.add(:answer, "does not belong to one of your challenges")
  end

  # One answer per question and per user.
  def question_not_already_answered
    return if answer.nil? || user.nil?
    return unless UserAnswer.joins(:answer)
                            .where(user_id: user_id, answers: { question_id: answer.question_id })
                            .exists?

    errors.add(:base, "This question has already been answered")
  end

  def answer_unchanged
    errors.add(:answer, "cannot be changed once validated") if answer_id_changed? || user_id_changed?
  end
end
