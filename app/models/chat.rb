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

  # After this delay, an unanswered question no longer blocks the chat
  # (e.g. the job was killed during a deploy).
  PENDING_TIMEOUT = 2.minutes

  # True while the last question has no answer yet (or the answer is still
  # being written). Used to accept only one question at a time.
  def awaiting_reply?
    last_message = messages.chronological.last
    return false if last_message.nil?
    return false if last_message.created_at < PENDING_TIMEOUT.ago

    last_message.user? || last_message.content.blank?
  end
end
