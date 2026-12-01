class Answer < ApplicationRecord
  belongs_to :question
  has_one :user_answer, dependent: :destroy
end
