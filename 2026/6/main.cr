alias Vertex = Int32

def find_with_index(enumerable, &) 
  enumerable.each_with_index do |value, idx|
    return {value, idx} if yield value, idx
  end

  {nil, -1}
end

class CompressedSparseRow
  def initialize
    @vertices = Array(Vertex).new
    @offsets = Array(Int32?).new
    @edges = Array(Int32).new
  end

  def add_vertex(vertex)
    return if @vertices.includes?(vertex)

    @vertices.push(vertex)
    @offsets.push(nil)
  end

  def add_edge(a, b)
    aidx = @vertices.index(a)
    bidx = @vertices.index(b)

    raise Exception.new("vertex #{a} does not exist") if aidx.nil?
    raise Exception.new("vertex #{b} does not exist") if bidx.nil?
    raise Exception.new("edge cannot be made between two of the same vertices ") if aidx == bidx

    add_edge_one_way(aidx, bidx)
    add_edge_one_way(bidx, aidx)
  end

  def grid
    _, origin_corner_vidx = find_with_index(@vertices) do |vertex, vidx|
      edges_count_for_vertex_idx(vidx) == 2
    end

    distances_from_origin_corner = distance_walk(
      Hash(Int32, Int32).new(initial_capacity: @vertices.size),
      0,
      [origin_corner_vidx],
    )

    *adjacent_corner_vidxs, opposite_corner_vidx = distances_from_origin_corner
      .keys
      .select { |vidx| vidx != origin_corner_vidx && edges_count_for_vertex_idx(vidx) == 2 }
      .sort { |aidx, bidx| distances_from_origin_corner[aidx] <=> distances_from_origin_corner[bidx] }
    adjacent_corner_vidx = adjacent_corner_vidxs[0]

    col_count = distances_from_origin_corner[adjacent_corner_vidx] + 1
    row_count = (@vertices.size / col_count).to_i32

    distances_from_adjacent_corner = distance_walk(
      Hash(Int32, Int32).new(initial_capacity: @vertices.size),
      0,
      [adjacent_corner_vidx],
    )

    cells = Array(Int32).new(@vertices.size, 0)
    coords = Array({Int32, Int32}).new(@vertices.size, {0, 0})

    @vertices.each_with_index do |vertex, vidx|
      row = ((distances_from_origin_corner[vidx] + distances_from_adjacent_corner[vidx] - (col_count - 1)) / 2).to_i32
      col = ((distances_from_origin_corner[vidx] - distances_from_adjacent_corner[vidx] + (col_count - 1)) / 2).to_i32

      cells[row * col_count + col] = vidx
      coords[vidx] = {row, col}
    end

    Grid.new(@vertices, row_count, col_count, cells, coords)
  end

  private def edges_range_for_vertex_idx(vidx)
    edges_start = @offsets[vidx]
    return {0, 0} if edges_start.nil?

    edges_end = @offsets[vidx+1..].find { |offset| !offset.nil? } || @edges.size
    {edges_start, edges_end}
  end

  private def edges_count_for_vertex_idx(vidx)
    edges_start, edges_end = edges_range_for_vertex_idx(vidx)
    edges_end - edges_start
  end

  private def edges_for_vertex_idx(vidx)
    edges_start, edges_end = edges_range_for_vertex_idx(vidx)
    @edges[edges_start...edges_end]
  end

  private def distance_walk(distances, distance, vertices)
    next_vertices = vertices
      .flat_map { |vidx|
        distances[vidx] = distance

        edges_for_vertex_idx(vidx)
      }
      .uniq
      .reject { |vidx| distances.has_key?(vidx) }

    if vertices.empty?
      distances
    else
      distance_walk(distances, distance+1, next_vertices)
    end
  end

  private def add_edge_one_way(aidx, bidx)
    aoffset = @offsets[aidx]

    nooffset = nil
    nidx = @offsets[aidx+1..].index { |offset| !offset.nil? }

    if nidx
      # Get full index since the search started after A.
      nidx += aidx + 1
      noffset = @offsets[nidx]
    end

    if nidx && noffset
      # We need to shift the edges for vertices after A to the right by 1,
      # and update all of their offsets to match the edge shift.
      @edges[noffset+1..] = @edges[noffset..]
      @edges[noffset] = bidx

      @offsets[nidx..].each_with_index do |offset, idx|
        @offsets[idx+nidx] = offset+1 if offset
      end

      @offsets[aidx] = noffset if @offsets[aidx].nil?
    else
      # A is the last vertex, its edge will be added to the end.
      @edges.push(bidx)

      @offsets[aidx] = @edges.size - 1 if @offsets[aidx].nil?
    end
  end
end

class Grid
  @vertices : Array(Vertex)
  @row_count : Int32
  @col_count : Int32
  @cells : Array(Int32)
  @coords : Array({Int32, Int32})

  def initialize(vertices, row_count, col_count, cells, coords)
    @vertices = vertices
    @row_count = row_count
    @col_count = col_count
    @cells = cells
    @coords = coords
  end

  def centers
    row_float = (@row_count - 1) / 2
    col_float = (@col_count - 1) / 2

    rows = (row_float.floor.to_i32..row_float.ceil.to_i32)
    cols = (col_float.floor.to_i32..col_float.ceil.to_i32)
    centers = Array(Int32).new(rows.size*cols.size)

    rows.flat_map { |row|
      @cells[row*@col_count+cols.begin..row*@col_count+cols.end].map { |idx| @vertices[idx] }
    }
  end
end

puts "Building CSR"
csr = CompressedSparseRow.new()

STDIN.each_line do |line|
  start_ends = line.split("-", 2, remove_empty: true)
  next if start_ends.size < 2

  a = start_ends[0].to_i
  bs = Set.new(start_ends[1].split(",", remove_empty: true).map(&.to_i))
  bs.delete(a)

  csr.add_vertex(a)

  bs.each do |b|
    csr.add_vertex(b)
    csr.add_edge(a, b)
  end
end

puts "Building Grid"
grid = csr.grid

puts "Centers: #{grid.centers}"
