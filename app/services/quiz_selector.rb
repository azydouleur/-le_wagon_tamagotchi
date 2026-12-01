
class QuizSelector
  class Error < StandardError; end
  class InsufficientQuestions < Error; end

  REVIEW_COUNT = 2

  def self.next_for(user:, level:, bank: ChallengeBuilder.bank)
    Challenge::CATEGORIES.each do |category|
      begin
        return new(
          user: user,
          category: category,
          level: level,
          bank: bank
        ).call
      rescue InsufficientQuestions
        next
      end
    end

    nil
  end

  def initialize(user:, category:, level:, bank: ChallengeBuilder.bank)
    @user = user
    @category = category
    @level = level.to_i
    @bank = bank
  end

  def call
    questions = @bank.dig(@category, @level).to_a

    correct_questions = history
      .select { |content, score| score == Answer::CORRECT_SCORE }
      .map(&:first)

    answered_questions = history.map(&:first)

    failed_questions = answered_questions - correct_questions

    failed_topics = questions
      .select { |q| failed_questions.include?(q["question"]) }
      .filter_map { |q| q["topic"] }
      .uniq

    unseen = questions.reject do |q|
      answered_questions.include?(q["question"])
    end

    reviews = unseen.select do |q|
      failed_topics.include?(q["topic"])
    end.first(REVIEW_COUNT)

    retries = questions.select do |q|
      failed_questions.include?(q["question"])
    end

    selected = (reviews + unseen + retries)
      .uniq
      .first(Challenge::QUESTIONS_COUNT)

    if selected.size < Challenge::QUESTIONS_COUNT
      raise InsufficientQuestions, "Not enough remaining questions"
    end

    { @category => { @level => selected } }
  end

  private

  def history
    @history ||= @user.user_answers
      .joins(answer: { question: :challenge })
      .where(challenges: {
        category: @category,
        level: @level,
        user_id: @user.id
      })
      .pluck("questions.content", "answers.score")
  end
end
