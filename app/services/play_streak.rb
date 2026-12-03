# Counts how many days in a row the player has answered at least one question.
# The streak still counts if the player has not played yet today.
#
#   PlayStreak.new(user).days # => 3
class PlayStreak
  def initialize(user, today: Date.current)
    @user = user
    @today = today
  end

  def days
    played_days = @user.user_answers.pluck(:created_at).map(&:to_date).uniq.to_set
    day = played_days.include?(@today) ? @today : @today - 1
    streak = 0

    while played_days.include?(day)
      streak += 1
      day -= 1
    end

    streak
  end
end
