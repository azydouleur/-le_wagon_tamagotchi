class User < ApplicationRecord
has_many :challenges, dependent: :destroy
has_many :user_answers, dependent: :destroy
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable
  validates :tama_name, presence: true, message: "Give a name to your pet"
end
