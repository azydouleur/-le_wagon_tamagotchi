class ChatsController < ApplicationController
  before_action :set_challenge
  before_action :require_completed_challenge

  def show
    @chat = @challenge.chat
    @messages = @chat ? @chat.messages.chronological : Message.none
  end

  private

  def set_challenge
    @challenge = current_user.challenges.find(params[:challenge_id])
  end

  def require_completed_challenge
    return if @challenge.completed?

    redirect_to challenge_path(@challenge), alert: "Finish the challenge before chatting with your Tama."
  end
end
