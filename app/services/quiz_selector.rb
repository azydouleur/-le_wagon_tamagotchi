class QuizSelector
  class Error < StandardError; end
  class InsufficientQuestions < Error; end

  REVIEW_COUNT = 2

  def self.next_for(user:, level:, bank: ChallengeBuilder.bank)
    [false, true].each do |allow_review|
      Challenge::CATEGORIES.each do |category|
        begin
          return new(
            user: user,
            category: category,
            level: level,
            bank: bank
          ).call(allow_review: allow_review)
        rescue InsufficientQuestions
          next
        end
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

  def call(allow_review: false)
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

    if allow_review && selected.any?
      mastered = questions.select do |q|
        correct_questions.include?(q["question"])
      end

      selected = (selected + mastered)
        .uniq
        .first(Challenge::QUESTIONS_COUNT)
    end

    if selected.size < Challenge::QUESTIONS_COUNT
      raise InsufficientQuestions, "Not enough remaining questions"
    end

    { @category => { @level => selected } }
  end


  def progress
    questions = @bank.dig(@category, @level).to_a

    correct_contents = history
      .select { |content, score| score == Answer::CORRECT_SCORE }
      .map(&:first)
      .uniq

    answered_contents = history.map(&:first).uniq

    topics = questions
      .select { |q| q["topic"].present? }
      .group_by { |q| q["topic"] }

    topics.transform_values do |entries|
      contents = entries.map { |q| q["question"] }.uniq

      total = contents.count
      correct = (contents & correct_contents).count
      answered = (contents & answered_contents).count

      status = if answered.zero?
                 "not_started"
               elsif total >= 2 && correct == total
                 "mastered"
               else
                 "learning"
               end

      {
        total: total,
        answered: answered,
        correct: correct,
        remaining: total - correct,
        percentage: (correct.to_f / total * 100).round,
        status: status
      }
    end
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
