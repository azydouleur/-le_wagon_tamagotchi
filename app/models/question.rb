class Question < ApplicationRecord
  # Every question offers exactly 4 answers, only one of them correct.
  ANSWERS_COUNT = 4

  belongs_to :challenge
  has_many :answers, dependent: :destroy

  validates :content, presence: true
  validate :challenge_not_full, on: :create

  private

  # A challenge holds at most Challenge::QUESTIONS_COUNT questions.
  def challenge_not_full
    return if challenge.nil?
    return if challenge.questions.count < Challenge::QUESTIONS_COUNT

    errors.add(:challenge, "already has #{Challenge::QUESTIONS_COUNT} questions")
  end
end
