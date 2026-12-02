# Shared helpers for the AI chat tests (Developer 4).
# Loaded with `require_relative "../support/chat_test_helpers"`.

# Stands in for a RubyLLM chat: records what it receives, answers instantly,
# and never calls the real API (no cost, no network, deterministic tests).
class FakeLlmClient
  Response = Struct.new(:content)

  attr_reader :instructions, :history, :question

  def initialize(reply: "Good question! What do you think `map` returns?", error: nil)
    @reply = reply
    @error = error
    @history = []
  end

  def with_instructions(text)
    @instructions = text
    self
  end

  def add_message(role:, content:)
    @history << { role: role, content: content }
  end

  # Like RubyLLM: yields the answer piece by piece (one word per chunk here),
  # then returns the complete response.
  def ask(content)
    raise @error if @error

    @question = content
    @reply.split(/(?<= )/).each { |word| yield Response.new(word) } if block_given?
    Response.new(@reply)
  end
end

module ChatTestHelpers
  # Makes AiCompanion use `client` for the rest of the test.
  def use_fake_llm(client = FakeLlmClient.new)
    @original_client_factory = AiCompanion.client_factory
    AiCompanion.client_factory = -> { client }
    client
  end

  def restore_llm
    AiCompanion.client_factory = @original_client_factory if @original_client_factory
  end

  def create_player(email, tama_name: "Pixel", level: 1)
    User.create!(
      email: email, password: "password123", tama_name: tama_name,
      feeling: "happy", level: level, xp: 0, satisfaction: 50
    )
  end

  # Same shape as the quiz bank: 5 questions, 4 answers each, 1 correct.
  def build_challenge(user, category: "Ruby", level: 1)
    challenge = user.challenges.create!(category: category, level: level)
    Challenge::QUESTIONS_COUNT.times do |index|
      question = challenge.questions.create!(content: "Question #{index + 1}?")
      question.answers.create!(content: "Right #{index + 1}", score: Answer::CORRECT_SCORE)
      3.times { |i| question.answers.create!(content: "Wrong #{index + 1}.#{i}", score: 0) }
    end
    challenge
  end

  # Answers every question; the first `correct` ones are answered correctly.
  def answer_all_questions(challenge, user, correct: 3)
    challenge.questions.order(:id).each_with_index do |question, index|
      score = index < correct ? Answer::CORRECT_SCORE : 0
      UserAnswer.create!(user: user, answer: question.answers.where(score: score).order(:id).first)
    end
  end
end
