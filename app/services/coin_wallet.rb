# Coins of a player, computed by Ruby from the quiz history (no column, no migration).
# Coins are earned once a quiz is completed:
#   2 coins per right answer + 5 bonus coins for a perfect quiz (5/5 = 15 coins).
# About 5 good quizzes buy a first item of the shop (ShopItem prices: 40 to 300).
#
#   wallet = CoinWallet.new(current_user)
#   wallet.balance             # => 42
#   wallet.missing_for(item)   # => 8 (coins still needed)
class CoinWallet
  COINS_PER_CORRECT_ANSWER = 2
  PERFECT_QUIZ_BONUS = 5

  # Coins won by one completed quiz.
  def self.coins_for_score(score)
    coins = score * COINS_PER_CORRECT_ANSWER
    coins += PERFECT_QUIZ_BONUS if score == Challenge::QUESTIONS_COUNT
    coins
  end

  def initialize(user)
    @user = user
  end

  # Nothing can be bought yet (shop "coming soon"), so balance = coins earned.
  # Buying will subtract the purchases here.
  def balance
    earned
  end

  def can_afford?(item)
    balance >= item.price
  end

  def missing_for(item)
    [ item.price - balance, 0 ].max
  end

  # One SQL query: for each challenge of the player, how many questions were
  # answered and how many correctly. Only completed challenges earn coins.
  def earned
    @earned ||= UserAnswer.joins(answer: :question)
                          .where(user_id: @user.id)
                          .group("questions.challenge_id")
                          .pluck(Arel.sql("COUNT(DISTINCT questions.id)"),
                                 Arel.sql("COUNT(DISTINCT CASE WHEN answers.score = #{Answer::CORRECT_SCORE} THEN questions.id END)"))
                          .sum { |answered, correct| answered == Challenge::QUESTIONS_COUNT ? self.class.coins_for_score(correct) : 0 }
  end
end
