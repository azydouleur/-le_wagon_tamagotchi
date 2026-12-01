class User < ApplicationRecord
has_many :challenges, dependent: :destroy
has_many :user_answers, dependent: :destroy
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable
  validates :tama_name, presence: { message: "Give a name to your pet" }, length: { maximum: 20 }, format: { with: /\A\w+\z/, message: "only letters, numbers and underscores" }
  validates :feeling, presence: true
  validates :level, presence: true
  validates :xp, presence: true
  validates :satisfaction, presence: true
end
