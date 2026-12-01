require "test_helper"

class ChallengeTest < ActiveSupport::TestCase
  setup do
    @user = create_user
  end

  def build_challenge(**attributes)
    Challenge.new({ user: @user, category: "Ruby", level: 1 }.merge(attributes))
  end

  test "is valid with a known category and level" do
    assert build_challenge.valid?
  end

  test "accepts every allowed category" do
    Challenge::CATEGORIES.each do |category|
      assert build_challenge(category: category).valid?, "#{category} should be valid"
    end
  end

  test "is invalid without a category" do
    assert_not build_challenge(category: nil).valid?
  end

  test "is invalid with an unknown category" do
    assert_not build_challenge(category: "Banana").valid?
  end

  test "is invalid without a level" do
    assert_not build_challenge(level: nil).valid?
  end

  test "is invalid with a level outside the allowed range" do
    assert_not build_challenge(level: 0).valid?
    assert_not build_challenge(level: 4).valid?
  end

  def create_user
    User.create!(
      email: "player@example.com", password: "password123", tama_name: "Tama",
      feeling: "happy", level: 1, xp: 0, satisfaction: 50
    )
  end
end
