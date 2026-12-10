-- Workspace rules wiki https://wiki.hypr.land/configuring/core/rules/workspace-rules/
-- Add your workspace rules here. Increment the workspace number as you go. Do not have duplicate workspaces.
-- hl.workspace_rule({ workspace = "name:gaming", monitor = PRIMARY_MONITOR, default = true })

hl.workspace_rule({
    workspace = "1",
    monitor = MONITOR1,
    default = true,
    persistent = true,
    layout = "master",
})

hl.workspace_rule({
    workspace = "2",
    monitor = MONITOR1,
    persistent = true,
    layout = "scrolling",
})

hl.workspace_rule({
    workspace = "3",
    monitor = MONITOR2,
    default = true,
    persistent = true,
    layout = "dwindle",
})

hl.workspace_rule({
    workspace = "special:scratch",
    layout_opts = {
        column_width = 0.6,
    },
    layout = "scrolling",
})
