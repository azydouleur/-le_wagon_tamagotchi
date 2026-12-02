class MessagesController < ApplicationController
  # Technical protection against abuse and excessive AI calls (not a learning quota).
  rate_limit to: 10, within: 1.minute, only: :create,
             by: -> { current_user.id },
             with: -> { redirect_to conversation_path, alert: "Your Tama needs a short break. Try again in a minute." }

  before_action :set_challenge
  before_action :require_completed_challenge

  # POST /challenges/:challenge_id/chat/messages
  def create
    chat = Chat.find_or_create_for!(@challenge)
    # The role is set here, never read from the params.
    message = chat.messages.new(role: Message::USER_ROLE, content: message_params[:content])

    # The lock serializes simultaneous submits on this chat:
    # one question at a time, never two AI calls in parallel.
    status = chat.with_lock do
      if chat.awaiting_reply?
        :busy
      elsif message.save
        :saved
      else
        :invalid
      end
    end

    case status
    when :busy
      redirect_to conversation_path, alert: "Your Tama is still answering your previous question."
    when :invalid
      redirect_to conversation_path, alert: message.errors.full_messages.to_sentence
    else
      answer(message)
    end
  end

  private

  # Step 4: synchronous answer (the page reloads once the AI has answered).
  # Step 5 will move this call to a background job with streaming.
  def answer(message)
    AiCompanion.new(message.chat).reply!
    redirect_to conversation_path
  rescue AiCompanion::Error
    # Removing the unanswered question unblocks the chat.
    message.destroy
    redirect_to conversation_path, alert: "Your Tama couldn't answer right now. Please try again."
  end

  # Another player's challenge raises RecordNotFound -> 404.
  def set_challenge
    @challenge = current_user.challenges.find(params[:challenge_id])
  end

  def require_completed_challenge
    return if @challenge.completed?

    redirect_to challenge_path(@challenge), alert: "Finish the challenge before chatting with your Tama."
  end

  # Results screen, scrolled to the conversation.
  def conversation_path
    challenge_path(params[:challenge_id], anchor: "chat")
  end

  def message_params
    params.expect(message: [ :content ])
  end
end
