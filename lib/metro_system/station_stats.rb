module MetroSystem
  class StationStats
    attr_accessor :collected, :discounts, :passenger_counts

    def initialize
      @collected = 0
      @discounts = 0
      @passenger_counts = Hash.new(0)
    end
  end
end