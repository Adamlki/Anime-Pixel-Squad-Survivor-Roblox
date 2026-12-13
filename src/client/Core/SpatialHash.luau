--!strict
-- SpatialHash.luau
-- Lightweight 2D spatial hash grid for O(1) neighbor hit detection, magnet pickup, and targeting

local SpatialHash = {}
SpatialHash.__index = SpatialHash

function SpatialHash.new(cellSize: number)
	return setmetatable({
		cellSize = cellSize or 96,
		cells = {} :: {[number]: {number}},
	}, SpatialHash)
end

local function hashCoords(cx: number, cy: number): number
	-- Cantor/bit-pack safe for [-32000, 32000] grid coords
	return (cx + 32768) * 65536 + (cy + 32768)
end

function SpatialHash:clear()
	table.clear(self.cells)
end

function SpatialHash:insert(id: number, x: number, y: number)
	local cs = self.cellSize
	local cx = math.floor(x / cs)
	local cy = math.floor(y / cs)
	local key = hashCoords(cx, cy)
	local bucket = self.cells[key]
	if not bucket then
		bucket = { id }
		self.cells[key] = bucket
	else
		table.insert(bucket, id)
	end
end

function SpatialHash:queryRadius(x: number, y: number, radius: number, outList: {number})
	table.clear(outList)
	local cs = self.cellSize
	local minCx = math.floor((x - radius) / cs)
	local maxCx = math.floor((x + radius) / cs)
	local minCy = math.floor((y - radius) / cs)
	local maxCy = math.floor((y + radius) / cs)

	for cy = minCy, maxCy do
		for cx = minCx, maxCx do
			local bucket = self.cells[hashCoords(cx, cy)]
			if bucket then
				for i = 1, #bucket do
					table.insert(outList, bucket[i])
				end
			end
		end
	end
end

return SpatialHash
