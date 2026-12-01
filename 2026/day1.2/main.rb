freq = {}
File.readlines('input.txt', chomp: true).each do |line|
  id = line.to_i
  freq[id] ||= 0
  freq[id] += 1
end

sorted_freq = freq.sort {|a, b| b[1] <=> a[1]}
puts sorted_freq[-1][0] * sorted_freq[-2][0] * sorted_freq[-3][0]