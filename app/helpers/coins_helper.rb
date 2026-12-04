# Coin balance of the signed-in player, shared by the dashboard, the shop
# and the success page (one SQL query per page).
module CoinsHelper
  def coin_wallet
    @coin_wallet ||= CoinWallet.new(current_user)
  end
end
