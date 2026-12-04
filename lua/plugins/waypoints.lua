-- Waypoints: smarter marks. The module lives in lua/waypoints/init.lua;
-- this is a "virtual" spec so lazy.nvim can load it on first use.
local function wp(fn, ...)
  local args = { ... }
  return function() require("waypoints")[fn](unpack(args)) end
end

return {
  {
    name = "waypoints",
    dir = vim.fn.stdpath("config") .. "/lua/waypoints",
    virtual = true, -- already on the rtp via the config dir; nothing to install
    event = { "BufReadPost", "BufNewFile" },
    keys = {
      { "m<Space>", wp("toggle"), desc = "Waypoint: drop / remove" },
      { "'", wp("dock"), desc = "Waypoints: dock" },
      { "]'", wp("cycle", 1), desc = "Next waypoint" },
      { "['", wp("cycle", -1), desc = "Prev waypoint" },
      { "<leader>fw", wp("pick"), desc = "Find waypoints" },
    },
    cmd = { "Waypoints", "WaypointsClear" },
    config = function(_, opts) require("waypoints").setup(opts) end,
  },
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      table.insert(opts.sections.lualine_x, 1, {
        function() return require("waypoints").status() end,
        cond = function() return package.loaded["waypoints"] ~= nil end,
        color = function() return { fg = Snacks.util.color("WaypointSign") } end,
      })
    end,
  },
}
