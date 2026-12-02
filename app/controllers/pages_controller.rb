class PagesController < ApplicationController
  skip_before_action :authenticate_user!, only: [ :home ]

  def home
  end

  def dashboard
    @tamagotchi_satisfaction = TamagotchiSatisfaction.new(current_user)
  end
end
