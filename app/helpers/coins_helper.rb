# Coin balance of the signed-in player, shared by the dashboard, the shop
# and the success page (one SQL query per page).
module CoinsHelper
  def coin_wallet
    @coin_wallet ||= CoinWallet.new(current_user)
  end

  # The player's purchases by item key: { "cap" => #<Purchase> }
  def shop_purchases
    @shop_purchases ||= current_user.purchases.index_by(&:item_key)
  end

  # What the Tamagotchi wears, by slot: { "head" => #<Purchase cap> }
  def equipped_by_slot
    shop_purchases.values.select(&:equipped?).index_by { |purchase| purchase.item.slot }
  end
end
