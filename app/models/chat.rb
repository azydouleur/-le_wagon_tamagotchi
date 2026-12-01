class Chat < ApplicationRecord
  belongs_to :challenge
  has_many :messages, dependent: :destroy

  validates :challenge_id, uniqueness: true

  def self.find_or_create_for!(challenge)
    challenge.with_lock do
      challenge.chat || challenge.create_chat!(title: default_title_for(challenge))
    end
  end

  def self.default_title_for(challenge)
    category = challenge.category.presence || "Challenge"
    "#{category.capitalize} debrief"
  end

end
