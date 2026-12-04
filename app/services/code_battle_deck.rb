class CodeBattleDeck
  Prompt = Data.define(:id, :category, :text, :choices, :correct_choice)

  def self.draw(excluding:)
    entries = ChallengeBuilder.bank.flat_map do |category, levels|
      levels.fetch(Challenge::LEVELS.begin).map { |entry| [category, entry] }
    end
    unused = entries.reject { |_, entry| excluding.include?(entry.fetch("id")) }
    pool = unused.size >= Challenge::QUESTIONS_COUNT ? unused : entries
    pool.sample(Challenge::QUESTIONS_COUNT).map { |category, entry| build_prompt(category, entry) }
  end

  def self.build_prompt(category, entry)
    correct = entry.fetch("correct")
    choices = [correct, *entry.fetch("wrong")].shuffle
    Prompt.new(id: entry.fetch("id"), category: category, text: entry.fetch("question"),
               choices: choices, correct_choice: choices.index(correct))
  end
  private_class_method :build_prompt
end
