class Challenge < ApplicationRecord
  CATEGORIES = [ "Ruby", "OOP", "SQL", "HTML/CSS", "JavaScript", "Rails" ].freeze
  # 1 = beginner, 2 = intermediate, 3 = advanced
  # TODO: confirm the mapping with user.level with the gamification developer.
  LEVELS = (1..3)
  QUESTIONS_COUNT = 5

  belongs_to :user
  has_one :chat, dependent: :destroy
  has_many :questions, dependent: :destroy
  has_many :answers, through: :questions
  has_many :user_answers, through: :answers

  validates :category, presence: true, inclusion: { in: CATEGORIES }
  validates :level, presence: true, inclusion: { in: LEVELS }

  # First question (in creation order) the user has not answered yet.
  def current_question
    questions.where.not(id: answered_question_ids).order(:id).first
  end

  def answered_count
    user_answers.count
  end

  # Score is computed by Ruby from the stored answers, never by the AI.
  def score
    user_answers.where(answers: { score: Answer::CORRECT_SCORE }).count
  end

  def completed?
    questions.exists? && current_question.nil?
  end

  private

  def answered_question_ids
    user_answers.select("answers.question_id")
  end
end
