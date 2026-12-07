Cell = Struct.new(:value, :row, :col, :matrix) do
  def tree?
    value == '#'
  end

  def empty?
    value == '.'
  end

  def neighbors
    offsets = [
        [-1, 0], [0, -1], [0, 1], [1, 0], [-1, -1], [-1, 1], [1, -1], [1, 1]
    ]
    @neighbors ||= offsets.collect { |o| matrix.get_cell(row + o.first, col + o.last) }.compact
  end
  
  def to_s
    inspect
  end

  def distance(other)
    a = self.row - other.row
    b = self.col - other.col
    return Math.sqrt(a*a + b*b)
  end

  def direction(other)
    a = other.row - self.row
    b = other.col - self.col
    [a <=> 0, b <=> 0]
  end

  def <=>(b)
      self.direction(b) <=> [0, 0]
  end

  def inspect
    "<cell #{value}@(#{row}, #{col})>"
  end
end

class CellMatrix
  include Enumerable

  def initialize(rows, *args)
    @rows = rows.dup.freeze
    each do |cell|
      cell.matrix = self
    end
    super(*args)
  end

  def rows
    @rows
  end

  def cols
    @cols ||= 0.upto(rows[0].length - 1).collect { |i| rows.collect { |r| r[i] } }
  end

  def each
    if block_given?
      rows.each { |r| r.each { |c| yield c } }
    else
      Enumerator.new do |y|
        rows.each { |r| r.each { |c| y << c } }
      end
    end
  end

  def each_row
    rows.each { |r| yield r }
  end

  def each_col
    cols.each { |c| yield c }
  end

  def get_cell(row, col)
    return nil if row < 0 || row > rows.length - 1 || col < 0 || col > cols.length - 1
    rows[row][col]
  end

  def visualize(method = :value, options = {})
    rows.collect { |r| r.collect(&method).collect do |v|
      if [true, false].include?(v)
        v ? '#' : '.'
      else
        v
      end
    end.join('') }.join("\n")
  end
end

class ForestMap < CellMatrix
  def distance_map
    return @distance_map unless @distance_map.nil?

    @distance_map = {}
    trees = self.find_all(&:tree?)
    while tree = trees.shift do
      @distance_map[tree] ||= {}
      trees.each do |o|
        @distance_map[tree][o] = tree.distance(o)
      end
    end
    @distance_map
  end

  def is_isosceles_right_triangle(a, b, c)
    first = angle(a, b, c).round(8)
    second = angle(b, c, a).round(8)
    (first == 45 && second == 90) || (first == 90 && second == 45) || (first == 45 && second == 45)
  end

  def triangles
    return @triangles unless @triangles.nil?
    
    @triangles = Set.new

    trees = find_all(&:tree?)
    while a = trees.shift do
      other_trees = trees.dup
      while b = other_trees.shift do
        other_trees.each do |c|
          @triangles.add([a, b, c]) if is_isosceles_right_triangle(a, b, c)
        end
      end
    end

    @triangles
  end

  def find_by_distance(cell, distance)
    @find_by_distance ||= {}
    key = [cell, distance]
    return @find_by_distance[key] if @find_by_distance[key]
    @find_by_distance[key] = distance_map[cell].find_all { |pair| pair[1] == distance }.collect(&:first)
  end

  def angle(origin, a, b)
    oa_row = a.row - origin.row
    oa_col = a.col - origin.col
    ob_row = b.row - origin.row
    ob_col = b.col - origin.col
    dot = oa_row * ob_row + oa_col * ob_col
    mag_a = Math.sqrt(oa_row * oa_row + oa_col * oa_col)
    mag_b = Math.sqrt(ob_row * ob_row + ob_col * ob_col)
    x = [[dot / (mag_a * mag_b), 1].min, -1].max
    begin
      radians = Math.acos(x)
    rescue Math::DomainError
      throw "#{x} out of domain: #{origin}, #{a}, #{b}"
    end
    radians * (180.0 / Math::PI)
  end

  def pairwise(array)
    stack = array.dup
    
    Enumerator.new do |y|
      while item = stack.shift do
        stack.each { |other| y << [item, other] }
      end
    end
  end
  
  def find_triangles(cells, distance)
    key = [cells, distance]
    @find_triangles ||= {}
    return @find_triangles[key] unless @find_triangles[key].nil?
    found = []
    if cells.length == 1
      (distance_map[cells[0]].values || []).each do |distance|
        pairwise(find_by_distance(cells[0], distance)).select { |pair| is_isosceles_right_triangle(cells[0], pair[0], pair[1]) }.each { |pair| found << [cells[0], *pair]}
      end
    elsif cells.length == 2
      others = cells.collect { |c| find_by_distance(c, distance)}
      intesection = others[0].intersection(others[1])
      intesection.each do |cell| 
        if is_isosceles_right_triangle(*cells, cell)
          found << [*cells, cell]
        end
      end
    else
      throw "need to pass one or two cells"
    end
    @find_triangles[key] = found
  end

  def find_squares
    return @find_squares unless @find_squares.nil?

    @find_squares = Set.new
    total = self.find_all(&:tree?).count
    count = 0
    self.each do |cell|
      if cell.tree?
        puts "Tree: #{count} / #{total}"
        (distance_map[cell].values || []).each do |distance|
          # other, distance = pair
          # match = is_square(cell, distance)
          # puts [cell, match].inspect if match[0] && match[1] && match[1].length > 3
          # @find_squares.add(match.last.first.sort.reverse) if match.last && match.last.length > 0
          cell_triangles = find_triangles([cell], distance)
          # puts cell_triangles.inspect
          adjacent_triangles = cell_triangles.each do |tri|
            find_triangles(tri[1..], distance).each do |adj_tri|
              square = [*tri, adj_tri[2]].sort.reverse
              @find_squares.add(square)
            end
          end
          adjacent_triangles.each 
        end
        @distance_map[cell] = {}
        count += 1
      end
    end
    @find_squares
  end
end

maps = []
rows = []
File.readlines(File.join(__dir__, 'input.txt'), chomp: true).each do |line|
  if line.empty?
    maps << ForestMap.new(rows)
    rows = []
  else
    rows << line.split('').each_with_index.collect { |c, i| Cell.new(c, rows.length, i) }
  end
end

puts maps.collect(&:find_squares).collect(&:size)