--!strict
-- PoolManager.luau
-- Strict GuiObject pooling to eliminate GC stutters and Instance.new spikes at 60 FPS

local PoolManager = {}
PoolManager.__index = PoolManager

export type Pool<T> = {
	_free: {T},
	_factory: () -> T,
	_reset: ((T) -> ())?,
	acquire: (self: Pool<T>) -> T,
	release: (self: Pool<T>, item: T) -> (),
}

function PoolManager.new<T>(initialSize: number, factory: () -> T, resetFn: ((T) -> ())?): Pool<T>
	local self = setmetatable({
		_free = {},
		_factory = factory,
		_reset = resetFn,
	}, PoolManager)

	for _ = 1, initialSize do
		local obj = factory()
		if resetFn then
			resetFn(obj)
		end
		table.insert(self._free, obj)
	end
	return (self :: any) :: Pool<T>
end

function PoolManager:acquire()
	local n = #self._free
	if n > 0 then
		local obj = self._free[n]
		self._free[n] = nil
		return obj
	end
	return self._factory()
end

function PoolManager:release(item: any)
	if self._reset then
		self._reset(item)
	end
	table.insert(self._free, item)
end

return PoolManager
