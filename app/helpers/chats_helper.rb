module ChatsHelper
  # Only these tags survive in the Tama's answers (whitelist, defense in depth).
  MARKDOWN_TAGS = %w[p br strong em code pre ul ol li blockquote a].freeze
  MARKDOWN_ATTRIBUTES = %w[href].freeze

  # Converts the Markdown written by the AI into safe HTML:
  # 1. Redcarpet escapes any HTML the AI wrote (escape_html) and only keeps
  #    http/https/mailto links (safe_links_only);
  # 2. sanitize keeps only the whitelisted tags and attributes.
  # Never `raw` or `html_safe` on AI output without this.
  def chat_markdown(text)
    renderer = Redcarpet::Render::HTML.new(escape_html: true, safe_links_only: true, hard_wrap: true)
    markdown = Redcarpet::Markdown.new(renderer, fenced_code_blocks: true, no_intra_emphasis: true, lax_spacing: true)

    sanitize(markdown.render(text.to_s), tags: MARKDOWN_TAGS, attributes: MARKDOWN_ATTRIBUTES)
  end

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
