WAYPOINT_SEQUENCE = 'roygbv'.split('')

index_map = Hash[*WAYPOINT_SEQUENCE.each_with_index.collect {|w, i| [w, i]}.flatten]

distance_map = {}
WAYPOINT_SEQUENCE.each do |from|
  distance_map[from] = {}
  WAYPOINT_SEQUENCE.each do |to|
    to_i = index_map[to]
    from_i = index_map[from]
    distance_map[from][to] = if to_i > from_i
      to_i - from_i
    else
      WAYPOINT_SEQUENCE.length - (from_i - to_i)
    end
  end
end

File.readlines('input.txt', chomp: true).each do |line|
  traveled = 0
  cur_waypoint = 'r'
  line.split('').each do |next_waypoint|
    traveled += distance_map[cur_waypoint][next_waypoint]
    cur_waypoint = next_waypoint
  end
  puts traveled
end
