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

  test "has ten questions per category and level and 180 in total" do
    total = 0

    each_level do |category, level, questions|
      label = "#{category} level #{level}"
      assert_kind_of Array, questions, label
      assert_equal 10, questions.size, label
      total += questions.size
    end

    assert_equal 180, total
  end

  test "has a unique id and a topic for every question" do
    seen_ids = {}

    each_question do |label, entry|
      assert_kind_of Hash, entry, label
      id = entry["id"]
      topic = entry["topic"]
      assert_nonblank_string id, "#{label}: id"
      assert_nonblank_string topic, "#{label}: topic"
      refute seen_ids.key?(id), "#{label}: id #{id} already used by #{seen_ids[id]}"
      seen_ids[id] = label
    end
  end

  test "has five topics with two distinct variants per category and level" do
    each_level do |category, level, questions|
      label = "#{category} level #{level}"
      topics = questions.group_by { |entry| entry.fetch("topic") }
      assert_equal 5, topics.size, label

      topics.each do |topic, variants|
        context = "#{label}, topic #{topic}"
        assert_equal 2, variants.size, context
        assert_equal 2, variants.map { |entry| entry.fetch("question") }.uniq.size, context
      end
    end
  end

  test "every question has content, one correct answer and three distinct wrong ones" do
    each_question do |label, entry|
      assert_nonblank_string entry["question"], "#{label}: question"
      assert_nonblank_string entry["correct"], "#{label}: correct answer"

      wrong = entry["wrong"]
      assert_kind_of Array, wrong, "#{label}: wrong answers"
      assert_equal Question::ANSWERS_COUNT - 1, wrong.size, "#{label}: wrong answers count"
      wrong.each { |answer| assert_nonblank_string answer, "#{label}: wrong answer" }

      answers = [entry["correct"], *wrong].map(&:strip)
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

  def assert_nonblank_string(value, label)
    assert_kind_of String, value, label
    refute_empty value.strip, label
  end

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
