-- Simplified Chinese texts of collection mode (specs/045-collection-mode). Keys are the English texts of enUS.lua.
local _, ns = ...

ns.Collect.Translate("zhCN", function(L)
    -- Mode.lua
    L["%d h %02d min"] = "%d小时%02d分钟"
    L["Off."] = "已关闭。"
    L["On, %s left. New records: %d, reminders: %d."] = "已开启，剩余%s。新记录：%d，提醒：%d。"
    L["Collection mode: %s"] = "收集模式：%s"
    L["Collection mode is on for %s."] = "收集模式已开启，持续%s。"
    L["Collection mode has ended: its time is over. New records: %d, reminders: %d."] = "收集模式已结束：时间到了。新记录：%d，提醒：%d。"
    L["Collection mode is off. New records: %d, reminders: %d."] = "收集模式已关闭。新记录：%d，提醒：%d。"
    L["Collection mode has ended: sharing was turned off. New records: %d, reminders: %d."] =
        "收集模式已结束：共享已关闭。新记录：%d，提醒：%d。"
    L["Turn on the shared database first."] = "请先开启共享渔获数据库。"

    -- Reminder.lua
    L["You have been away for a while: the game logs you out in about 5 minutes. Move your character to stay."] =
        "你已经离开一段时间了：游戏将在大约5分钟后让你登出。移动角色即可留下。"
    L["You have been away for a while: the game may log you out soon. Move your character to stay."] =
        "你已经离开一段时间了：游戏可能很快会让你登出。移动角色即可留下。"
    L["The game is logging you out for inactivity. Press Cancel in its window to stay."] =
        "由于长时间没有操作，游戏正在让你登出。在游戏窗口中点击“取消”即可留下。"
    L["This is a test of the reminder."] = "这是提醒的测试。"
    L["The test rings in 10 seconds: put the game in the background."] = "测试将在10秒后响起：请把游戏切换到后台。"
    L["Turn on collection mode first."] = "请先开启收集模式。"

    -- Page.lua
    L["Collection mode"] = "收集模式"
    L["Asks other players for their catch records more often than usual and sends only your own."] =
        "比平时更频繁地向其他玩家索取渔获记录，并且只发送你自己的记录。"
    L["Meant for preparing the bundled database."] = "用于准备内置数据库。"
    L["While it is on, the addon reminds you before the game logs you out for inactivity."] =
        "开启期间，在游戏因长时间没有操作而让你登出之前，插件会提醒你。"
    L["Collect catch records"] = "收集渔获记录"
    L["Length: %s"] = "时长：%s"
    L["-30 min"] = "-30分钟"
    L["+30 min"] = "+30分钟"
    L["Start collecting (%s)"] = "开始收集（%s）"
    L["Stop collecting (%s left)"] = "停止收集（剩余%s）"
end)
