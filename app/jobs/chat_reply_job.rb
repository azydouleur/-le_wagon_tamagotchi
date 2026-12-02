# Fills the Tama's empty bubble while the AI writes (streaming), then saves the answer.
#
#   ChatReplyJob.perform_later(placeholder_message)
class ChatReplyJob < ApplicationJob
  queue_as :default

  # Sends the growing text at most every 0.1 s: smooth for the player,
  # without one broadcast per token.
  BROADCAST_INTERVAL = 0.1

  def perform(message)
    # Already answered (job run twice): never call the AI again.
    return if message.content.present?

    text = +""
    last_broadcast_at = 0.0

    answer = AiCompanion.new(message.chat).stream_answer do |chunk|
      text << chunk
      now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      next if now - last_broadcast_at < BROADCAST_INTERVAL

      last_broadcast_at = now
      broadcast_partial_text(message, text)
    end

    finish(message, answer.presence || AiCompanion::ERROR_REPLY)
  rescue AiCompanion::Error
    finish(message, AiCompanion::ERROR_REPLY)
  rescue StandardError
    # Unexpected bug: unblock the chat, then let the error reach the logs.
    finish(message, AiCompanion::ERROR_REPLY)
    raise
  end

  private

  # Updates only the text inside the bubble while the AI is writing.
  # html: is inserted as-is by Turbo, so the AI text MUST be escaped here.
  def broadcast_partial_text(message, text)
    Turbo::StreamsChannel.broadcast_update_to(
      message.conversation_stream,
      target: ActionView::RecordIdentifier.dom_id(message, :content),
      html: %(<p class="chat-bubble__streaming">#{ERB::Util.html_escape(text)}</p>)
    )
  end

  # Saves the final answer and replaces the bubble with its final rendering.
  def finish(message, content)
    message.update!(content: content)
    Turbo::StreamsChannel.broadcast_replace_to(
      message.conversation_stream,
      target: ActionView::RecordIdentifier.dom_id(message),
      partial: "messages/message", locals: { message: message }
    )
  end
end
