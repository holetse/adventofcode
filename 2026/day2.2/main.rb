WAYPOINT_SEQUENCE = 'roygbv'.split('')

index_map = Hash[*WAYPOINT_SEQUENCE.each_with_index.collect {|w, i| [w, i]}.flatten]

DISTANCE_MAP = {}
WAYPOINT_SEQUENCE.each do |from|
  DISTANCE_MAP[from] = {}
  WAYPOINT_SEQUENCE.each do |to|
    to_i = index_map[to]
    from_i = index_map[from]
    DISTANCE_MAP[from][to] = if to_i > from_i
      to_i - from_i
    else
      WAYPOINT_SEQUENCE.length - (from_i - to_i)
    end
  end
end

def rearrange(waypoints, cur_waypoint = 'r', freq = nil)
  return [] unless waypoints.length > 0
  freq ||= waypoints.tally
  next_waypoint = freq.find_all { |pair| pair[1] > 0 }
                      .sort {|a, b| DISTANCE_MAP[cur_waypoint][b[0]] <=> DISTANCE_MAP[cur_waypoint][a[0]]}
                      .first[0]
  freq[next_waypoint] -= 1
  [next_waypoint] + rearrange(waypoints[1..], next_waypoint, freq)
end

File.readlines('input.txt', chomp: true).each do |line|
  traveled = 0
  cur_waypoint = 'r'
  rearrange(line.split('')).each do |next_waypoint|
    traveled += DISTANCE_MAP[cur_waypoint][next_waypoint]
    cur_waypoint = next_waypoint
  end
  puts traveled
end
