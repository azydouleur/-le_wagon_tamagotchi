
require "test_helper"

class QuizSelectorTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(
      email: "selector@example.com",
      password: "password123",
      tama_name: "Tama",
      feeling: "happy",
      level: 1,
      xp: 0,
      satisfaction: 50
    )

    @bank = ChallengeBuilder.bank
  end

  # SILO 5 - Adaptive quiz selection

  test "selects five questions for a new player" do
    questions = select_questions

    assert_equal 5, questions.count
    assert_equal @bank["Ruby"][1].first(5), questions
  end

  test "does not repeat correctly answered questions" do
    challenge = build_first_challenge

    answer_questions(challenge)

    completed_questions = challenge.questions.pluck(:content)

    selected_contents = select_questions.map do |question|
      question["question"]
    end

    assert_empty completed_questions & selected_contents
  end

  test "prioritizes new questions about failed topics" do
    challenge = build_first_challenge

    answer_questions(
      challenge,
      failed_topics: ["strings", "arrays"]
    )

    questions = select_questions

    assert_equal 5, questions.count

    assert_equal ["strings", "arrays"],
                 questions.first(2).map { |q| q["topic"] }

    assert_equal "ruby_1_strings_02", questions.first["id"]
    assert_equal "ruby_1_arrays_02", questions.second["id"]
  end

  test "keeps a failed question available when no variant remains" do
    challenge = build_first_challenge

    answer_questions(
      challenge,
      failed_topics: ["arrays"]
    )

    @bank["Ruby"][1] = @bank["Ruby"][1].reject do |q|
      q["id"] == "ruby_1_arrays_02"
    end

    questions = select_questions

    assert_includes questions.map { |q| q["id"] },
                    "ruby_1_arrays_01"
  end

  test "raises an error when all questions are already mastered" do
    2.times do
      challenge = ChallengeBuilder.new(
        user: @user,
        category: "Ruby",
        level: 1,
        bank: { "Ruby" => { 1 => select_questions } }
      ).call

      answer_questions(challenge)
    end

    assert_raises(QuizSelector::Error) do
      select_questions
    end
  end

  # SILO 6 - ChallengeBuilder integration

  test "challenge builder automatically adapts questions to player history" do
    first_challenge = ChallengeBuilder.new(
      user: @user,
      category: "Ruby",
      level: 1
    ).call

    answer_questions(
      first_challenge,
      failed_topics: ["strings", "arrays"]
    )

    expected_questions = select_questions.map do |q|
      q["question"]
    end

    next_challenge = ChallengeBuilder.new(
      user: @user,
      category: "Ruby",
      level: 1
    ).call

    assert_equal 5, next_challenge.questions.count
    assert_equal 20, next_challenge.answers.count

    assert_equal expected_questions.sort,
                 next_challenge.questions.pluck(:content).sort
  end

  # SILO 7 - Category selection

  test "selects Ruby first for a new player" do
    result = QuizSelector.next_for(
      user: @user,
      level: 1
    )

    assert_equal "Ruby", result.keys.first
  end

  test "moves to another category when Ruby is exhausted" do
    challenge = build_first_challenge

    answer_questions(challenge)

    bank = {
      "Ruby" => { 1 => @bank["Ruby"][1].first(5) },
      "OOP" => { 1 => @bank["OOP"][1] }
    }

    result = QuizSelector.next_for(
      user: @user,
      level: 1,
      bank: bank
    )

    assert_equal "OOP", result.keys.first
    assert_equal 5, result["OOP"][1].count
  end

  test "returns nil when no complete quiz is available" do
    challenge = build_first_challenge

    answer_questions(challenge)

    bank = {
      "Ruby" => { 1 => @bank["Ruby"][1].first(5) }
    }

    result = QuizSelector.next_for(
      user: @user,
      level: 1,
      bank: bank
    )

    assert_nil result
  end

  # SILO 8 - Automatic challenge creation

  test "automatically builds a challenge for a new player" do
    challenge = ChallengeBuilder.next_for(
      user: @user,
      level: 1
    )

    assert_equal "Ruby", challenge.category
    assert_equal @user, challenge.user
    assert_equal 1, challenge.level
    assert_equal 5, challenge.questions.count
    assert_equal 20, challenge.answers.count
  end

  test "builds a challenge in another category when Ruby is exhausted" do
    first_challenge = build_first_challenge

    answer_questions(first_challenge)

    bank = {
      "Ruby" => { 1 => @bank["Ruby"][1].first(5) },
      "OOP" => { 1 => @bank["OOP"][1] }
    }

    challenge = ChallengeBuilder.next_for(
      user: @user,
      level: 1,
      bank: bank
    )

    assert_equal "OOP", challenge.category
    assert_equal 5, challenge.questions.count
    assert_equal 20, challenge.answers.count
  end

  test "does not create a challenge when no questions are available" do
    assert_no_difference "Challenge.count" do
      result = ChallengeBuilder.next_for(
        user: @user,
        level: 1,
        bank: {}
      )

      assert_nil result
    end
  end

  # SILO 9 - Targeted revision

  test "completes remaining failed questions with mastered questions" do
    challenge = build_first_challenge

    answer_questions(
      challenge,
      failed_topics: ["arrays"]
    )

    bank = {
      "Ruby" => { 1 => @bank["Ruby"][1].first(5) }
    }

    result = QuizSelector.next_for(
      user: @user,
      level: 1,
      bank: bank
    )

    questions = result["Ruby"][1]

    assert_equal 5, questions.count
    assert_equal 5, questions.map { |q| q["id"] }.uniq.count
    assert_equal "ruby_1_arrays_01", questions.first["id"]
  end

  test "prefers another category over mastered questions" do
    challenge = build_first_challenge

    answer_questions(
      challenge,
      failed_topics: ["arrays"]
    )

    bank = {
      "Ruby" => { 1 => @bank["Ruby"][1].first(5) },
      "OOP" => { 1 => @bank["OOP"][1] }
    }

    result = QuizSelector.next_for(
      user: @user,
      level: 1,
      bank: bank
    )

    assert_equal "OOP", result.keys.first
  end

  test "never builds a quiz containing only mastered questions" do
    challenge = build_first_challenge

    answer_questions(challenge)

    bank = {
      "Ruby" => { 1 => @bank["Ruby"][1].first(5) }
    }

    assert_no_difference "Challenge.count" do
      result = ChallengeBuilder.next_for(
        user: @user,
        level: 1,
        bank: bank
      )

      assert_nil result
    end
  end

  # SILO 10 - Topic progression and mastery

  test "reports topics as not started for a new player" do
    progress = QuizSelector.new(
      user: @user,
      category: "Ruby",
      level: 1
    ).progress

    assert_equal 5, progress.count

    progress.each_value do |topic|
      assert_equal "not_started", topic[:status]
      assert_equal 0, topic[:correct]
      assert_equal 0, topic[:percentage]
    end
  end

  test "calculates progress based on correct answers" do
    challenge = build_first_challenge

    answer_questions(
      challenge,
      failed_topics: ["strings", "arrays"]
    )

    progress = QuizSelector.new(
      user: @user,
      category: "Ruby",
      level: 1
    ).progress

    assert_equal 50, progress["methods"][:percentage]
    assert_equal 0, progress["arrays"][:percentage]
    assert_equal 0, progress["strings"][:percentage]
    assert_equal "learning", progress["arrays"][:status]
    assert_equal 2, progress["arrays"][:remaining]
  end

  test "marks topics as mastered when all questions are correct" do
    2.times do
      challenge = ChallengeBuilder.new(
        user: @user,
        category: "Ruby",
        level: 1
      ).call

      answer_questions(challenge)
    end

    progress = QuizSelector.new(
      user: @user,
      category: "Ruby",
      level: 1
    ).progress

    progress.each_value do |topic|
      assert_equal "mastered", topic[:status]
      assert_equal 100, topic[:percentage]
      assert_equal 0, topic[:remaining]
    end
  end

  test "does not count the same correct question twice" do
    bank = {
      "Ruby" => {
        1 => @bank["Ruby"][1].first(5)
      }
    }

    2.times do
      challenge = ChallengeBuilder.new(
        user: @user,
        category: "Ruby",
        level: 1,
        bank: bank
      ).call

      answer_questions(challenge)
    end

    progress = QuizSelector.new(
      user: @user,
      category: "Ruby",
      level: 1
    ).progress

    assert_equal 1, progress["arrays"][:correct]
    assert_equal 50, progress["arrays"][:percentage]
    assert_equal "learning", progress["arrays"][:status]
  end

  # SILO 11 - Automatic difficulty progression

  test "starts a new player at beginner difficulty" do
    challenge = ChallengeBuilder.next_for(
      user: @user
    )

    assert_equal 1, challenge.level
    assert_equal 5, challenge.questions.count
  end

  test "moves to intermediate when beginner questions are mastered" do
    first_challenge = build_first_challenge

    answer_questions(first_challenge)

    bank = {
      "Ruby" => {
        1 => @bank["Ruby"][1].first(5),
        2 => @bank["Ruby"][2]
      }
    }

    challenge = ChallengeBuilder.next_for(
      user: @user,
      bank: bank
    )

    assert_equal 2, challenge.level
    assert_equal "Ruby", challenge.category
    assert_equal 5, challenge.questions.count
  end

  test "consolidates failed questions before increasing difficulty" do
    first_challenge = build_first_challenge

    answer_questions(
      first_challenge,
      failed_topics: ["arrays"]
    )

    bank = {
      "Ruby" => {
        1 => @bank["Ruby"][1].first(5),
        2 => @bank["Ruby"][2]
      }
    }

    challenge = ChallengeBuilder.next_for(
      user: @user,
      bank: bank
    )

    assert_equal 1, challenge.level

    failed_question = @bank["Ruby"][1].find do |q|
      q["id"] == "ruby_1_arrays_01"
    end

    assert_includes challenge.questions.pluck(:content),
                    failed_question["question"]
  end

  test "returns nil when all available difficulties are exhausted" do
    first_challenge = build_first_challenge

    answer_questions(first_challenge)

    bank = {
      "Ruby" => {
        1 => @bank["Ruby"][1].first(5)
      }
    }

    assert_no_difference "Challenge.count" do
      assert_nil ChallengeBuilder.next_for(
        user: @user,
        bank: bank
      )
    end
  end

  # Private helper methods

  private

  def select_questions
    QuizSelector.new(
      user: @user,
      category: "Ruby",
      level: 1,
      bank: @bank
    ).call["Ruby"][1]
  end

  def build_first_challenge
    ChallengeBuilder.new(
      user: @user,
      category: "Ruby",
      level: 1,
      bank: { "Ruby" => { 1 => select_questions } }
    ).call
  end

  def answer_questions(challenge, failed_topics: [])
    challenge.questions.each do |question|
      entry = @bank["Ruby"][1].find do |q|
        q["question"] == question.content
      end

      score = failed_topics.include?(entry["topic"]) ? 0 : 1

      answer = question.answers.find_by!(score: score)

      UserAnswer.create!(
        user: @user,
        answer: answer
      )
    end
  end
end
