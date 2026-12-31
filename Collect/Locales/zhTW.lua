-- Traditional Chinese texts of collection mode (specs/045-collection-mode). Keys are the English texts of enUS.lua.
local _, ns = ...

ns.Collect.Translate("zhTW", function(L)
    -- Mode.lua
    L["%d h %02d min"] = "%d小時%02d分鐘"
    L["Off."] = "已關閉。"
    L["On, %s left. New records: %d, reminders: %d."] = "已開啟，剩餘%s。新紀錄：%d，提醒：%d。"
    L["Collection mode: %s"] = "收集模式：%s"
    L["Collection mode is on for %s."] = "收集模式已開啟，持續%s。"
    L["Collection mode has ended: its time is over. New records: %d, reminders: %d."] = "收集模式已結束：時間到了。新紀錄：%d，提醒：%d。"
    L["Collection mode is off. New records: %d, reminders: %d."] = "收集模式已關閉。新紀錄：%d，提醒：%d。"
    L["Collection mode has ended: sharing was turned off. New records: %d, reminders: %d."] =
        "收集模式已結束：共享已關閉。新紀錄：%d，提醒：%d。"
    L["Turn on the shared database first."] = "請先開啟共享漁獲資料庫。"

    -- Reminder.lua
    L["You have been away for a while: the game logs you out in about 5 minutes. Move your character to stay."] =
        "你已經離開一段時間了：遊戲將在大約5分鐘後讓你登出。移動角色即可留下。"
    L["You have been away for a while: the game may log you out soon. Move your character to stay."] =
        "你已經離開一段時間了：遊戲可能很快會讓你登出。移動角色即可留下。"
    L["The game is logging you out for inactivity. Press Cancel in its window to stay."] =
        "由於長時間沒有操作，遊戲正在讓你登出。在遊戲視窗中點擊「取消」即可留下。"
    L["This is a test of the reminder."] = "這是提醒的測試。"
    L["The test rings in 10 seconds: put the game in the background."] = "測試將在10秒後響起：請把遊戲切換到背景。"
    L["Turn on collection mode first."] = "請先開啟收集模式。"

    -- Page.lua
    L["Collection mode"] = "收集模式"
    L["Asks other players for their catch records more often than usual and sends only your own."] =
        "比平時更頻繁地向其他玩家索取漁獲紀錄，並且只傳送你自己的紀錄。"
    L["Meant for preparing the bundled database."] = "用於準備插件內建的資料庫。"
    L["While it is on, the addon reminds you before the game logs you out for inactivity."] =
        "開啟期間，在遊戲因長時間沒有操作而讓你登出之前，插件會提醒你。"
    L["Collect catch records"] = "收集漁獲紀錄"
    L["Length: %s"] = "時長：%s"
    L["-30 min"] = "-30分鐘"
    L["+30 min"] = "+30分鐘"
    L["Start collecting (%s)"] = "開始收集（%s）"
    L["Stop collecting (%s left)"] = "停止收集（剩餘%s）"
end)
