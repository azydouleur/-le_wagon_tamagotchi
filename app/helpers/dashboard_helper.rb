# Turns the player's XP into a fill percentage (0-100).
module DashboardHelper
  # TODO: confirm this scale with the gamification developer.
  XP_PER_LEVEL = 100

  # Progress inside the current level: XP left over after the completed levels
  def xp_percent(user)
    gauge_percent(user.xp.to_i % XP_PER_LEVEL, XP_PER_LEVEL)
  end

  def gauge_percent(value, max)
    (value / max.to_f * 100).clamp(0, 100).round
  end
end
