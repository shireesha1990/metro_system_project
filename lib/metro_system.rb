require 'pp'
require_relative 'metro_system/metro_error'   # Load first for error handling
require_relative 'metro_system/metro_card'
require_relative 'metro_system/station_stats'

module MetroSystem
  BASE_CHARGES = {
    'ADULT' => 200,
    'SENIOR_CITIZEN' => 100,
    'KID' => 50
  }.freeze

  STATIONS = %w[CENTRAL AIRPORT].freeze

  class Core  # Renamed from MetroSystem to avoid confusion
    def initialize
      @cards = {} # card_id => MetroSystem::MetroCard
      @stations = Hash[STATIONS.map { |s| [s, MetroSystem::StationStats.new] }]
    end

    def process_input(file_path = nil)
      input_source = if file_path && File.exist?(file_path)
                       File.open(file_path, 'r')
                     else
                       $stdin
                     end

      input_source.each_line do |line|
        process_line(line)
      end
    rescue Errno::ENOENT => e
      raise MetroSystem::MetroError.new("File not found: #{file_path}. Error: #{e.message}")
    rescue StandardError => e
      raise MetroSystem::MetroError.new("An unexpected error occurred: #{e.message}")
    ensure
      input_source.close if input_source != $stdin && input_source.respond_to?(:close)
    end

    private

    def process_line(line)
      parts = line.strip.split
      return if parts.empty?

      command = parts[0]

      case command
      when 'BALANCE'
        card_id = parts[1]
        balance = parts[2].to_i
        @cards[card_id] ||= MetroSystem::MetroCard.new
        @cards[card_id].balance = balance
      when 'CHECK_IN'
        card_id = parts[1]
        passenger_type = parts[2]
        from_station = parts[3]

        return unless @cards.key?(card_id)
        raise MetroSystem::MetroError.new("Invalid station: #{from_station}") unless STATIONS.include?(from_station)
        raise MetroSystem::MetroError.new("Invalid passenger type: #{passenger_type}") unless BASE_CHARGES.key?(passenger_type)

        card = @cards[card_id]
        stats = @stations[from_station]

        base = BASE_CHARGES[passenger_type]
        if card.pending
          cost = base / 2
          stats.discounts += base / 2
          card.pending = false
        else
          cost = base
          card.pending = true
        end

        fee = 0
        if card.balance < cost
          recharge = cost - card.balance
          fee = (recharge * 0.02).to_i
          card.balance += recharge
        end

        stats.collected += cost + fee
        card.balance -= cost
        stats.passenger_counts[passenger_type] += 1
      when 'PRINT_SUMMARY'
        print_summary
      else
        raise MetroSystem::MetroError.new("Unknown command: #{command}")
      end
    end

    def print_summary
      STATIONS.each do |station|
        stats = @stations[station]
        puts "TOTAL_COLLECTION #{station} #{stats.collected} #{stats.discounts}"
        puts 'PASSENGER_TYPE_SUMMARY'
        sorted_types = stats.passenger_counts.sort_by { |type, cnt| [-cnt, type] }
        sorted_types.each do |type, cnt|
          puts "#{type} #{cnt}"
        end
      end
    end
  end
end
puts "Usage"
# Example usage:
begin
  MetroSystem::Core.new.process_input('input/input2.txt')
rescue MetroSystem::MetroError => e
  puts "Metro System Error: #{e.message}"
end