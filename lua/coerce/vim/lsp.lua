--- Extra vim.lsp utilities.
local M = {}

local pack = function(...)
	-- selene: allow(mixed_table)
	return { n = select("#", ...), ... }
end

--- Sends an LSP request and waits for its response.
---
--- This is a task function. Closing the task cancels the request.
---
--- Returns the arguments of the LSP response handler: `err, result, ctx, config`.
---
---@async
---@param client any The vim.lsp.Client.
---@param method string
---@param params table
---@param bufnr integer
---@return any ...
local function request(client, method, params, bufnr)
	return vim.async.await(function(cb)
		local ok, request_id = client:request(method, params, cb, bufnr)
		if not ok or request_id == nil then
			cb({ code = -32603, message = "Client " .. client.name .. " has shut down." }, nil, {
				method = method,
				client_id = client.id,
				bufnr = bufnr,
				params = params,
			})
			return
		end
		return {
			close = function(_, done)
				client:cancel_request(request_id)
				if done then
					done()
				end
			end,
		}
	end)
end

--- Returns whether any LSP client supports the rename method.
--
--- This function only considers clients connected to the current buffer. We are not interested in
--- clients that might be somewhere but are meaningless for the purposes of the rename.
---
---@return boolean
function M.does_any_client_support_rename()
	local clients = vim.lsp.get_clients()
	for _, client in pairs(clients) do
		if
			vim.lsp.buf_is_attached(0, client.id) and client:supports_method("textDocument/rename")
		then
			return true
		end
	end
	return false
end

--- Renames all references to the symbol under the cursor.
---
--- This is a task function.
---
--- This is a tweaked copy of Neovim’s implementation at
--- https://github.com/neovim/neovim/blob/efa45832ea02e777ce3f5556ef3cd959c164ec24/runtime/lua/vim/lsp/buf.lua#L298.
---
---@async
---@param new_name string
---@return boolean success Whether any client has succeeded in renaming.
function M.rename(new_name)
	local api = vim.api
	local util = require("vim.lsp.util")
	local ms = require("vim.lsp.protocol").Methods

	local bufnr = api.nvim_get_current_buf()
	local clients = vim.lsp.get_clients({
		bufnr = bufnr,
		name = nil,
		-- Clients must at least support rename, prepareRename is optional
		method = ms.textDocument_rename,
	})
	local has_any_success = false

	if #clients == 0 then
		return has_any_success
	end

	local win = api.nvim_get_current_win()

	---@async
	---@param name string
	local function rename(client, name)
		local params = util.make_position_params(win, client.offset_encoding)
		params.newName = name
		local handler = client.handlers[ms.textDocument_rename]
			or vim.lsp.handlers[ms.textDocument_rename]
		local result = pack(request(client, ms.textDocument_rename, params, bufnr))
		if not result[1] then
			has_any_success = true
		end
		handler(unpack(result, 1, result.n))
	end

	for idx, client in ipairs(clients) do
		if client:supports_method(ms.textDocument_prepareRename) then
			local params = util.make_position_params(win, client.offset_encoding)
			local err, result = request(client, ms.textDocument_prepareRename, params, bufnr)
			if err or result == nil then
				if idx >= #clients then
					local msg = err and ("Error on prepareRename: " .. (err.message or ""))
						or "Nothing to rename"
					vim.notify(msg, vim.log.levels.INFO)
				end
			else
				rename(client, new_name)
			end
		else
			assert(
				client:supports_method(ms.textDocument_rename),
				"Client must support textDocument/rename"
			)
			rename(client, new_name)
		end
	end

	return has_any_success
end

return M
