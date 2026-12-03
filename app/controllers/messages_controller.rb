class MessagesController < ApplicationController
  include CompletedChallengeAccess

  # Technical protection against abuse and excessive AI calls (not a learning quota).
  rate_limit to: 10, within: 1.minute, only: :create,
             by: -> { current_user.id },
             with: -> { redirect_to conversation_path, status: :see_other, alert: "Your Tama needs a short break. Try again in a minute." }

  # POST /challenges/:challenge_id/chat/messages
  def create
    chat = Chat.find_or_create_for!(@challenge)
    # The role is set here, never read from the params.
    message = chat.messages.new(role: Message::USER_ROLE, content: message_params[:content])
    placeholder = nil

    # The lock serializes simultaneous submits on this chat:
    # one question at a time, never two AI calls in parallel.
    status = chat.with_lock do
      if chat.awaiting_reply?
        :busy
      elsif message.save
        # Empty Tama bubble ("..."), filled by ChatReplyJob while the AI writes.
        placeholder = chat.messages.create!(role: Message::ASSISTANT_ROLE, content: "")
        :saved
      else
        :invalid
      end
    end

    case status
    when :busy
      redirect_to conversation_path, status: :see_other, alert: "Your Tama is still answering your previous question."
    when :invalid
      redirect_to conversation_path, status: :see_other, alert: message.errors.full_messages.to_sentence
    else
      # The AI is called in the background: this request answers immediately.
      ChatReplyJob.perform_later(placeholder)

      respond_to do |format|
        format.turbo_stream # messages/create.turbo_stream.erb resets the form
        format.html { redirect_to conversation_path, status: :see_other }
      end
    end
  end

  private

  # Chat page (ChatsController#show).
  def conversation_path
    challenge_chat_path(params[:challenge_id])
  end

  def message_params
    params.expect(message: [ :content ])
  end
end
