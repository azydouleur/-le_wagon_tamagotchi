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
  validate :answer_belongs_to_a_challenge_of_the_user
  validate :question_not_already_answered, on: :create
  # A validated answer can never be changed afterwards.
  validate :answer_unchanged, on: :update

  before_create :guard_against_concurrent_answer

  def xp_eligible?
    return false unless persisted? && answer.correct?

    question = answer.question
    challenge = question.challenge

    previous_success = user.user_answers
      .joins(answer: { question: :challenge })
      .where(answers: { score: Answer::CORRECT_SCORE })
      .where(questions: { content: question.content })
      .where(challenges: {
        category: challenge.category,
        level: challenge.level
      })
      .where("user_answers.id < ?", id)
      .exists?

    !previous_success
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

  # The save transaction holds the challenge lock until the insert commits.
  def guard_against_concurrent_answer
    answer.question.challenge.lock!
    question_not_already_answered
    throw(:abort) if errors.any?
  end

  def answer_unchanged
    errors.add(:answer, "cannot be changed once validated") if answer_id_changed? || user_id_changed?
  end
end
