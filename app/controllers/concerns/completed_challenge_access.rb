# Shared by the chat controllers (ChatsController, MessagesController):
# only the owner of a completed challenge can see or use its chat.
module CompletedChallengeAccess
  extend ActiveSupport::Concern

  included do
    before_action :set_challenge
    before_action :require_completed_challenge
  end

  private

  # Scoping through current_user is the access control:
  # another player's challenge raises RecordNotFound -> 404.
  def set_challenge
    @challenge = current_user.challenges.find(params[:challenge_id])
  end

  # Contract from Developer 2: Challenge#completed?
  def require_completed_challenge
    return if @challenge.completed?

    redirect_to challenge_path(@challenge), status: :see_other, alert: "Finish the challenge before chatting with your Tama."
  end
end
