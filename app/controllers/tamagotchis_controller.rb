class TamagotchisController < ApplicationController
  # GET /tamagotchi/edit
  # Small page to rename the pet (opened from the navbar menu).
  def edit
  end

  # PATCH /tamagotchi
  def update
    current_user.tama_name = params.require(:user)[:tama_name].to_s.strip

    if current_user.save(context: :rename)
      redirect_to root_path, notice: "Your Tamagotchi is now called #{current_user.tama_name}."
    else
      render :edit, status: :unprocessable_entity
    end
  end
end
