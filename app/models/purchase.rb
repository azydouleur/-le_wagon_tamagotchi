# An item of the shop owned by a player.
# Bought with PurchasesController (coins checked by CoinWallet).
class Purchase < ApplicationRecord
  belongs_to :user

  validates :item_key, inclusion: { in: ->(_purchase) { ShopItem.keys } },
                       uniqueness: { scope: :user_id }
  validate :item_unlocked, on: :create

  scope :equipped, -> { where(equipped: true) }

  # The catalog entry (name, slot, price) of this purchase
  def item
    ShopItem.find(item_key)
  end

  private

  # The crown needs level 5 (ShopItem#locked_for?)
  def item_unlocked
    return if item.nil? || user.nil?

    errors.add(:item_key, "is locked until level #{item.min_level}") if item.locked_for?(user)
  end
end
