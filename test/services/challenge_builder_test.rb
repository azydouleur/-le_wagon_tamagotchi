require "test_helper"

class ChallengeBuilderTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(
      email: "player@example.com", password: "password123", tama_name: "Tama",
      feeling: "happy", level: 1, xp: 0, satisfaction: 50
    )
  end

  test "builds a challenge with five questions of four answers and a single correct one" do
    challenge = ChallengeBuilder.new(user: @user, category: "Ruby", level: 1).call

    assert challenge.persisted?
    assert_equal @user, challenge.user
    assert_equal Challenge::QUESTIONS_COUNT, challenge.questions.count
    challenge.questions.each do |question|
      assert_equal Question::ANSWERS_COUNT, question.answers.count
      assert_equal 1, question.answers.where(score: Answer::CORRECT_SCORE).count
    end
  end

  test "a replay after a completed quiz uses unseen questions" do
    first = ChallengeBuilder.next_for(user: @user)
    first.questions.each do |question|
      UserAnswer.create!(user: @user, answer: question.answers.find_by!(score: 0))
    end
    assert first.completed?

    replay = ChallengeBuilder.next_for(user: @user)

    assert_equal [first.category, first.level], [replay.category, replay.level]
    assert_equal Challenge::QUESTIONS_COUNT, replay.questions.count
    assert_empty first.questions.pluck(:content) & replay.questions.pluck(:content)
  end

  test "the stored correct answer matches the bank" do
    bank = { "Ruby" => { 1 => Array.new(5) { |i| entry(i) } } }
    challenge = ChallengeBuilder.new(user: @user, category: "Ruby", level: 1, bank: bank).call

    challenge.questions.each do |question|
      index = question.content[/\d+/]
      assert_equal "Right #{index}", question.answers.find_by(score: Answer::CORRECT_SCORE).content
    end
  end

  test "works for every category and level of the bank" do
    Challenge::CATEGORIES.each do |category|
      Challenge::LEVELS.each do |level|
        assert ChallengeBuilder.new(user: @user, category: category, level: level).call.persisted?
      end
    end
  end

  test "raises when the bank has too few questions" do
    bank = { "Ruby" => { 1 => Array.new(4) { |i| entry(i) } } }

    assert_raises(ChallengeBuilder::Error) do
      ChallengeBuilder.new(user: @user, category: "Ruby", level: 1, bank: bank).call
    end
    assert_equal 0, Challenge.count
  end

  test "saves nothing when an entry is invalid" do
    bank = { "Ruby" => { 1 => Array.new(4) { |i| entry(i) } + [ { "question" => "Q4", "correct" => "Right 4", "wrong" => [ "Right 4", "B", "C" ] } ] } }

    assert_raises(ActiveRecord::RecordInvalid) do
      ChallengeBuilder.new(user: @user, category: "Ruby", level: 1, bank: bank).call
    end
    assert_equal 0, Challenge.count
    assert_equal 0, Question.count
  end

  private

  def entry(index)
    { "question" => "Question #{index}", "correct" => "Right #{index}", "wrong" => [ "Wrong A", "Wrong B", "Wrong C" ] }
  end
  test "rejects questions with missing answers" do
    bank = {
      "Ruby" => {
        1 => Array.new(5) do |i|
          {
            "question" => "Question #{i}",
            "correct" => "Correct answer",
            "wrong" => ["Wrong A", "Wrong B"]
          }
        end
      }
    }
  
    assert_raises(ChallengeBuilder::Error) do
      ChallengeBuilder.new(
        user: @user,
        category: "Ruby",
        level: 1,
        bank: bank
      ).call
    end
  
    assert_equal 0, Challenge.count
  end
end

