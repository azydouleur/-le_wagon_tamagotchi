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
    "#{challenge.category.presence || 'Challenge'} debrief"
  end

  # True while the last question has no answer yet (or the answer is still
  # being written). Used to accept only one question at a time.
  def awaiting_reply?
    last_message = messages.chronological.last
    return false if last_message.nil?

    last_message.user? || last_message.content.blank?
  end
end
