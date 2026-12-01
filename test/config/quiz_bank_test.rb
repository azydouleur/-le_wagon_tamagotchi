require "test_helper"

# Guards the structure of config/quiz_bank.yml so a typo in the bank
# can never produce a broken challenge.
class QuizBankTest < ActiveSupport::TestCase
  BANK = YAML.load_file(Rails.root.join("config/quiz_bank.yml"))

  test "covers every challenge category" do
    assert_equal Challenge::CATEGORIES.sort, BANK.keys.sort
  end

  test "covers every level of every category" do
    BANK.each do |category, levels|
      assert_equal Challenge::LEVELS.to_a, levels.keys.sort, "#{category} levels"
    end
  end

  test "has enough questions to build a challenge for each category and level" do
    each_level do |category, level, questions|
      assert_operator questions.size, :>=, Challenge::QUESTIONS_COUNT, "#{category} level #{level}"
    end
  end

  test "every question has content, one correct answer and three distinct wrong ones" do
    each_question do |label, entry|
      assert entry["question"].present?, "#{label}: missing question"
      assert entry["correct"].present?, "#{label}: missing correct answer"
      assert_equal Question::ANSWERS_COUNT - 1, entry["wrong"].to_a.size, "#{label}: wrong answers count"

      answers = [ entry["correct"] ] + entry["wrong"]
      assert answers.all?(&:present?), "#{label}: blank answer"
      assert_equal answers.size, answers.uniq.size, "#{label}: duplicated answers"
    end
  end

  test "questions are unique inside a category" do
    BANK.each do |category, levels|
      questions = levels.values.flatten.map { |entry| entry["question"] }
      assert_equal questions.size, questions.uniq.size, "#{category} has duplicated questions"
    end
  end

  private

  def each_level
    BANK.each do |category, levels|
      levels.each { |level, questions| yield category, level, questions }
    end
  end

  def each_question
    each_level do |category, level, questions|
      questions.each_with_index do |entry, index|
        yield "#{category} level #{level} question #{index + 1}", entry
      end
    end
  end
end
