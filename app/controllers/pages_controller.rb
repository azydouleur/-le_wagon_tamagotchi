class PagesController < ApplicationController
  skip_before_action :authenticate_user!, only: [ :home ]

  def home
  end

  def dashboard
    @tamagotchi_satisfaction = TamagotchiSatisfaction.new(current_user)
    @streak = PlayStreak.new(current_user).days
    @latest_recaps = completed_challenges.first(2)
  end

  # GET /recaps
  # Every finished quiz, newest first, each linking to its AI recap.
  def recaps
    @challenges = completed_challenges
  end

  # GET /shop
  # Items are shown already; buying comes with the reward system.
  def shop
    @items = ShopItem.all
  end

  private

  def completed_challenges
    current_user.challenges.order(id: :desc).includes(:questions).select(&:completed?)
  end
end
