
class Challenge < ApplicationRecord
  CATEGORIES = ["Ruby", "OOP", "SQL", "HTML/CSS", "JavaScript", "Rails"].freeze
  LEVELS = (1..3)
  QUESTIONS_COUNT = 5

  belongs_to :user

  has_one :chat, dependent: :destroy
  has_many :questions, dependent: :destroy
  has_many :answers, through: :questions
  has_many :user_answers, through: :answers

  validates :category, presence: true, inclusion: { in: CATEGORIES }
  validates :level, presence: true, inclusion: { in: LEVELS }

  def current_question
    questions.where.not(id: answered_question_ids).order(:id).first
  end

  def answered_count
    user_answers.distinct.count("answers.question_id")
  end

  def correct_answers
    user_answers.where(answers: { score: Answer::CORRECT_SCORE })
  end

  def incorrect_answers
    user_answers.where(answers: { score: 0 })
  end

  def score
    correct_answers.distinct.count("answers.question_id")
  end

  def completed?
    questions.count == QUESTIONS_COUNT && current_question.nil?
  end

  private

  def answered_question_ids
    user_answers.select("answers.question_id")
  end
end
