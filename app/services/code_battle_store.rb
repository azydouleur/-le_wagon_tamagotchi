# Local playtest storage. Snapshots are shared by all requests in this Rails process.
class CodeBattleStore
  ROOMS = ActiveSupport::Cache::MemoryStore.new(expires_in: 2.hours)
  WRITE_LOCK = Mutex.new

  class RoomNotFound < StandardError; end

  def self.create(host)
    WRITE_LOCK.synchronize do
      code = SecureRandom.alphanumeric(16)
      code = SecureRandom.alphanumeric(16) while ROOMS.exist?(code)
      battle = CodeBattle.new(code: code, host: host)
      ROOMS.write(code, battle)
      battle
    end
  end

  def self.find(code)
    ROOMS.read(code) || raise(RoomNotFound)
  end

  def self.update(code)
    WRITE_LOCK.synchronize do
      battle = find(code)
      changed = yield battle
      ROOMS.write(code, battle) if changed
      [battle, changed]
    end
  end
end
