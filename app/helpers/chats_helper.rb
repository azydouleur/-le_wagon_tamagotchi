module ChatsHelper
  # User validations are currently commented out, so tama_name can be blank.
  def tama_name_for(user)
    user.tama_name.presence || "Tama"
  end

  # Messages of the challenge's chat, oldest first.
  # No chat yet (nothing sent so far) -> empty relation, no SQL query.
  def chat_messages_for(challenge)
    chat = challenge.chat
    chat ? chat.messages.chronological : Message.none
  end

  # Static opening line from the Tama: displayed only, never stored,
  # so opening the page costs no AI call and creates no chat.
  # The score is computed by Ruby (Challenge#score), never by the AI.
  def chat_greeting(challenge)
    if challenge.score == Challenge::QUESTIONS_COUNT
      "Perfect score! Want to dig deeper into a concept, or are you ready to move on?"
    else
      "We're going to go over the concepts you haven't mastered yet. Which one would you like to start with?"
    end
  end
end
