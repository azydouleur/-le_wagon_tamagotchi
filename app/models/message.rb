class Message < ApplicationRecord

  USER_ROLE = "user".freeze
  ASSISTANT_ROLE = "assistant".freeze
  ROLES = [ USER_ROLE, ASSISTANT_ROLE ].freeze

  # Protects the AI call (cost + prompt size) from huge user inputs.
  MAX_USER_CONTENT_LENGTH = 1_000

  belongs_to :chat

  validates :role, inclusion: { in: ROLES }
  # User messages must have content. Assistant messages may start empty:
  # they are created as placeholders and filled while the AI streams.
  validates :content, presence: true, length: { maximum: MAX_USER_CONTENT_LENGTH }, if: :user?

  # Stable ordering for the history (id breaks ties on identical timestamps).
  scope :chronological, -> { order(:created_at, :id) }

  def user?
    role == USER_ROLE
  end

  def assistant?
    role == ASSISTANT_ROLE
  end

end
