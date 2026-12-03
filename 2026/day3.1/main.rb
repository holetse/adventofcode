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
    self.each do |cell|
      if cell.tree?
        [*(self.rows[cell.row][cell.col + 1..] + self.cols[cell.col][cell.row + 1..])].find_all(&:tree?).each do |o|
          @distance_map[cell] ||= {}
          @distance_map[cell][o] = cell.distance(o).to_i
        end
      end
    end
    @distance_map
  end
  
  def is_square(top_left, distance)
    return false unless top_left && top_left.tree?
    top_right = get_cell(top_left.row + distance, top_left.col)
    bottom_left = get_cell(top_left.row, top_left.col + distance)
    bottom_right = get_cell(top_left.row + distance, top_left.col + distance)
    
    return ([top_right, bottom_left, bottom_right].find_all { |c| c.nil? || c.empty? }).empty?
  end

  def find_squares
    return @squares unless @squares.nil?

    @squares = Set.new
    self.each do |cell|
      if cell.tree?
        (distance_map[cell] || []).each do |pair|
          other, distance = pair
          @squares.add([cell, distance]) if is_square(cell, distance)
        end
      end
    end
    @squares
  end
end

maps = []
rows = []
File.readlines('input.txt', chomp: true).each do |line|
  if line.empty?
    maps << ForestMap.new(rows)
    rows = []
  else
    rows << line.split('').each_with_index.collect { |c, i| Cell.new(c, rows.length, i) }
  end
end

puts maps.collect(&:find_squares).collect(&:size)
