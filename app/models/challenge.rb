class Challenge < ApplicationRecord
  belongs_to :user
  has_one :chat, dependent: :destroy
  has_many :questions, dependent: :destroy
end
