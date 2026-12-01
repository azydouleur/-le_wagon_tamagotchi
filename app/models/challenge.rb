class Challenge < ApplicationRecord
  CATEGORIES = [ "Ruby", "OOP", "SQL", "HTML/CSS", "JavaScript", "Rails" ].freeze
  # 1 = beginner, 2 = intermediate, 3 = advanced
  # TODO: confirm the mapping with user.level with the gamification developer.
  LEVELS = (1..3)
  QUESTIONS_COUNT = 5

  belongs_to :user
  has_one :chat, dependent: :destroy
  has_many :questions, dependent: :destroy

  validates :category, presence: true, inclusion: { in: CATEGORIES }
  validates :level, presence: true, inclusion: { in: LEVELS }
end
