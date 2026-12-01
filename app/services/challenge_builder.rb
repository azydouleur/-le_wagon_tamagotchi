
class ChallengeBuilder
  class Error < StandardError; end

  BANK_PATH = Rails.root.join("config/quiz_bank.yml")

  def self.bank
    YAML.load_file(BANK_PATH)
  end

  def self.next_for(user:, level: nil, bank: self.bank)
    levels = level.nil? ? Challenge::LEVELS.to_a : [level.to_i]

    levels.each do |difficulty|
      selection = QuizSelector.next_for(
        user: user,
        level: difficulty,
        bank: bank
      )

      next if selection.nil?

      category = selection.keys.first

      return new(
        user: user,
        category: category,
        level: difficulty,
        bank: selection
      ).call
    end

    nil
  end

  def initialize(user:, category:, level:, bank: nil)
    @user = user
    @category = category
    @level = level.to_i
    @bank = bank
  end

  def call
    entries = pick_questions
    validate_entries!(entries)

    Challenge.transaction do
      challenge = Challenge.create!(
        user: @user,
        category: @category,
        level: @level
      )

      entries.each do |entry|
        create_question(challenge, entry)
      end

      challenge
    end
  end

  private

  def pick_questions
    bank = @bank || QuizSelector.new(
      user: @user,
      category: @category,
      level: @level
    ).call

    pool = bank.dig(@category, @level).to_a

    if pool.size < Challenge::QUESTIONS_COUNT
      raise Error, "Not enough questions"
    end

    pool.sample(Challenge::QUESTIONS_COUNT)
  end

  def validate_entries!(entries)
    entries.each do |entry|
      unless entry.is_a?(Hash) &&
             entry["wrong"].is_a?(Array) &&
             entry["wrong"].size == Question::ANSWERS_COUNT - 1
        raise Error, "Each question must have exactly three wrong answers"
      end
    end
  end

  def create_question(challenge, entry)
    question = challenge.questions.create!(
      content: entry["question"]
    )

    propositions = [[entry["correct"], Answer::CORRECT_SCORE]] +
                   entry["wrong"].map { |content| [content, 0] }

    propositions.shuffle.each do |content, score|
      question.answers.create!(
        content: content,
        score: score
      )
    end
  end
end
