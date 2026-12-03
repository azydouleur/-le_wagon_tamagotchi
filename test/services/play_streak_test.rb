require "test_helper"

class PlayStreakTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(email: "streak@example.com", password: "password123", tama_name: "Tama")
    challenge = @user.challenges.create!(category: "Ruby", level: 1)
    @answer = challenge.questions.create!(content: "Q?").answers.create!(content: "A", score: 1)
  end

  test "counts the days in a row, even if today is not played yet" do
    [1, 2, 4].each { |days_ago| play(days_ago.days.ago) }

    assert_equal 2, PlayStreak.new(@user).days
  end

  test "is zero without answers" do
    assert_equal 0, PlayStreak.new(@user).days
  end

  private

  def play(time)
    @user.user_answers.create!(answer: @answer, created_at: time)
  end
end
