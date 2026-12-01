class Answer < ApplicationRecord
  # score is 1 for the correct answer, 0 for the wrong ones
  CORRECT_SCORE = 1
  SCORES = [ 0, CORRECT_SCORE ].freeze

  belongs_to :question
  has_one :user_answer, dependent: :destroy

  validates :content, presence: true, uniqueness: { scope: :question_id }
  validates :score, inclusion: { in: SCORES }
  # Only one correct answer per question
  validates :score, uniqueness: { scope: :question_id, message: "only one correct answer per question" },
                    if: :correct?
  validate :question_not_full, on: :create

  def correct?
    score == CORRECT_SCORE
  end

  private

  # A question holds at most Question::ANSWERS_COUNT answers.
  def question_not_full
    return if question.nil?
    return if question.answers.count < Question::ANSWERS_COUNT

    errors.add(:question, "already has #{Question::ANSWERS_COUNT} answers")
  end
end
