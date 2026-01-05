module MetroSystem
  class MetroCard
    attr_accessor :balance, :pending

    def initialize(balance = 0)
      @balance = balance
      @pending = false
    end
  end
end