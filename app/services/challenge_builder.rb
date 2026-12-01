# Builds a challenge for a user from the static quiz bank (config/quiz_bank.yml):
# picks QUESTIONS_COUNT questions and creates their four shuffled answers,
# a single one being correct. Everything is saved in one transaction.
class ChallengeBuilder
  class Error < StandardError; end

  BANK_PATH = Rails.root.join("config/quiz_bank.yml")

  def self.bank
    YAML.load_file(BANK_PATH)
  end

  def initialize(user:, category:, level:, bank: self.class.bank)
    @user = user
    @category = category
    @level = level
    @bank = bank
  end

  def call
    entries = pick_questions

    Challenge.transaction do
      challenge = Challenge.create!(user: @user, category: @category, level: @level)
      entries.each { |entry| create_question(challenge, entry) }
      challenge
    end
  end

  private

  def pick_questions
    pool = @bank.dig(@category, @level.to_i).to_a
    raise Error, "Not enough questions for #{@category} level #{@level}" if pool.size < Challenge::QUESTIONS_COUNT

    pool.sample(Challenge::QUESTIONS_COUNT)
  end

  def create_question(challenge, entry)
    question = challenge.questions.create!(content: entry["question"])

    # Shuffled so the correct answer is not always in the same position.
    propositions = [ [ entry["correct"], Answer::CORRECT_SCORE ] ] +
                   entry["wrong"].map { |content| [ content, 0 ] }

    propositions.shuffle.each do |content, score|
      question.answers.create!(content: content, score: score)
    end
  end
end
