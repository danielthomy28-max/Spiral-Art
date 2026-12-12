--!strict
-- Hideout plots on one server: each player holds at most one plot, and no two players share one.
-- A saved plot is used again if it is still free, so a player usually gets the same plot back.
-- Pure: the caller keeps the State table and passes in user ids.

local Hideouts = {}

export type State = {
	count: number, -- how many plots this server has
	owners: { [number]: number }, -- plot index -> user id
}

-- A state with `count` plots, all free.
function Hideouts.new(count: number): State
	assert(count >= 1 and count % 1 == 0, "plot count must be a positive whole number")
	return { count = count, owners = {} }
end

-- The plot this user holds, or nil.
function Hideouts.plotOf(state: State, userId: number): number?
	for index, owner in state.owners do
		if owner == userId then
			return index
		end
	end
	return nil
end

-- Gives the user a plot and returns its index, or nil if every plot is taken.
-- A user who already holds a plot keeps it. Otherwise the saved plot `preferred` is used if free,
-- and the lowest free plot if not.
function Hideouts.claim(state: State, userId: number, preferred: number?): number?
	local existing = Hideouts.plotOf(state, userId)
	if existing ~= nil then
		return existing
	end

	if preferred ~= nil and preferred >= 1 and preferred <= state.count and preferred % 1 == 0 then
		if state.owners[preferred] == nil then
			state.owners[preferred] = userId
			return preferred
		end
	end

	for index = 1, state.count do
		if state.owners[index] == nil then
			state.owners[index] = userId
			return index
		end
	end
	return nil
end

-- Frees the user's plot and returns its index, or nil if they held none.
function Hideouts.release(state: State, userId: number): number?
	local index = Hideouts.plotOf(state, userId)
	if index ~= nil then
		state.owners[index] = nil
	end
	return index
end

return Hideouts
