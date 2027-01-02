-- Korean texts of collection mode (specs/045-collection-mode). Keys are the English texts of enUS.lua.
local _, ns = ...

ns.Collect.Translate("koKR", function(L)
    -- Mode.lua
    L["%d h %02d min"] = "%d시간 %02d분"
    L["Off."] = "꺼짐."
    L["On, %s left. New records: %d, reminders: %d."] = "켜짐, %s 남음. 새 기록: %d개, 알림: %d회."
    L["Collection mode: %s"] = "수집 모드: %s"
    L["Collection mode is on for %s."] = "수집 모드가 %s 동안 켜집니다."
    L["Collection mode has ended: its time is over. New records: %d, reminders: %d."] =
        "수집 모드가 끝났습니다: 시간이 다 되었습니다. 새 기록: %d개, 알림: %d회."
    L["Collection mode is off. New records: %d, reminders: %d."] = "수집 모드가 꺼졌습니다. 새 기록: %d개, 알림: %d회."
    L["Collection mode has ended: sharing was turned off. New records: %d, reminders: %d."] =
        "수집 모드가 끝났습니다: 공유가 꺼졌습니다. 새 기록: %d개, 알림: %d회."
    L["Turn on the shared database first."] = "먼저 공유 어획 데이터베이스를 켜세요."

    -- Reminder.lua
    L["You have been away for a while: the game logs you out in about 5 minutes. Move your character to stay."] =
        "한동안 자리를 비우셨습니다. 약 5분 후 게임에서 접속이 종료됩니다. 계속하려면 캐릭터를 움직이세요."
    L["You have been away for a while: the game may log you out soon. Move your character to stay."] =
        "한동안 자리를 비우셨습니다. 곧 게임에서 접속이 종료될 수 있습니다. 계속하려면 캐릭터를 움직이세요."
    L["The game is logging you out for inactivity. Press Cancel in its window to stay."] =
        "활동이 없어 게임이 접속을 종료하고 있습니다. 계속하려면 게임 창에서 취소를 누르세요."
    L["This is a test of the reminder."] = "알림 시험입니다."
    L["The test rings in 10 seconds: put the game in the background."] = "10초 후에 시험 알림이 울립니다. 게임을 백그라운드로 보내세요."
    L["Turn on collection mode first."] = "먼저 수집 모드를 켜세요."

    -- Page.lua
    L["Collection mode"] = "수집 모드"
    L["Asks other players for their catch records more often than usual and sends only your own."] =
        "다른 플레이어에게 어획 기록을 평소보다 자주 요청하고, 내 기록만 보냅니다."
    L["Meant for preparing the bundled database."] = "기본 제공 데이터베이스를 준비하기 위한 기능입니다."
    L["While it is on, the addon reminds you before the game logs you out for inactivity."] =
        "켜져 있는 동안, 활동이 없어 게임이 접속을 종료하기 전에 애드온이 알려 줍니다."
    L["Collect catch records"] = "어획 기록 수집"
    L["Length: %s"] = "시간: %s"
    L["-30 min"] = "-30분"
    L["+30 min"] = "+30분"
    L["Start collecting (%s)"] = "수집 시작 (%s)"
    L["Stop collecting (%s left)"] = "수집 중지 (%s 남음)"
end)
