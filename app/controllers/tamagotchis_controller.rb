class TamagotchisController < ApplicationController
  # PATCH /tamagotchi
  # Renames the player's pet from the dashboard.
  def update
    current_user.tama_name = params.require(:user)[:tama_name].to_s.strip

    if current_user.save(context: :rename)
      redirect_to root_path, notice: "Your Tamagotchi is now called #{current_user.tama_name}."
    else
      redirect_to root_path, alert: current_user.errors.full_messages.to_sentence
    end
  end
end
