class ChatsController < ApplicationController
  include CompletedChallengeAccess

  # GET /challenges/:challenge_id/chat
  #
  # Chat page, opened from the success page ("CHAT WITH ME").
  # GET never creates anything: the chat is created when the first message
  # is sent (MessagesController#create).
  def show
  end
end
