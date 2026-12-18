-- Traditional Chinese translation. Keys are the English texts of Locales/enUS.lua.
local _, ns = ...

ns.AddTranslation("zhTW", "繁體中文", function(L)
    -- Core.lua
    L["Fishing action (cast / hook)"] = "釣魚動作（拋竿 / 收竿）"
    L["Toggle fishing mode"] = "切換釣魚模式"
    L["Your saved data comes from a newer version of OneKeyFishing. Update the addon to avoid problems."] =
        "你的存檔資料來自較新版本的 OneKeyFishing。請更新插件以避免問題。"
    L["Your game client has no translation, so the addon is in English. Others, such as %s, are in /okf config."] =
        "你的遊戲客戶端沒有對應的翻譯，因此插件顯示為英文。" ..
        "其他語言（例如 %s）可在 /okf config 中選擇。"

    -- Gear.lua
    L["Fishing pole set."] = "已設定魚竿。"
    L["This item cannot be used as fishing gear."] = "此物品無法作為釣魚裝備。"
    L["Already in the list."] = "已在清單中。"
    L["Added."] = "已加入。"
    L["Fishing pole: automatic (best in bags)."] = "魚竿：自動（背包中最好的）。"
    L["Removed from fishing gear."] = "已從釣魚裝備中移除。"
    L["No fishing pole found in your bags."] = "背包中找不到魚竿。"
    L["Not in your bags: %s"] = "不在背包中：%s"
    L["Not in your bags."] = "此物品不在背包中。"
    L["No free bag space to take off %s."] = "背包沒有空位，無法卸下%s。"
    L["Fishing mode needs a free bag slot for %s."] = "釣魚模式需要一個背包空位來放%s。"
    L["an item"] = "一件物品"

    -- Bags.lua
    L["Cannot apply %s, skipping it until fishing mode is turned on again."] =
        "無法使用%s，在再次開啟釣魚模式前將略過它。"
    L["Not enough bag space to loot %s. It will be opened again when you free a bag slot."] =
        "背包空間不足，無法拾取%s。騰出背包空位後會再次開啟。"
    L["Cannot open %s, skipping it for this session."] = "無法開啟%s，本次遊戲中將略過它。"

    -- Action.lua
    L["You have not learned Fishing."] = "你尚未學會釣魚。"
    L["No key is bound to 'Fishing action'. Bind one in Options -> Keybindings -> OneKeyFishing."] =
        "「釣魚動作」尚未綁定按鍵。請在 選項 -> 按鍵設定 -> OneKeyFishing 中設定。"

    -- Mode.lua
    L["Cannot enter fishing mode in combat."] = "戰鬥中無法進入釣魚模式。"
    L["Cannot enter fishing mode while dead."] = "死亡狀態下無法進入釣魚模式。"
    L["Fishing mode %s."] = "釣魚模式%s。"
    L["ON"] = "已開啟"
    L["OFF"] = "已關閉"
    L["Restored game settings from an unfinished fishing session."] = "已從上次未正常結束的釣魚中還原遊戲設定。"
    L["Fishing mode is off. Press your 'Toggle fishing mode' key first."] = "釣魚模式未開啟。請先按「切換釣魚模式」鍵。"
    L["The fishing key is paused in combat."] = "釣魚鍵在戰鬥中暫停使用。"
    L["Leaving fishing mode after combat."] = "戰鬥結束後將離開釣魚模式。"
    L["Press %s to take your weapons back."] = "按 %s 重新裝備武器。"

    -- Auction.lua
    L["Scanning %d/%d"] = "掃描中 %d/%d"
    L["Scan fish prices"] = "掃描魚價"
    L["Auction scan finished: %d of %d price(s) found."] = "拍賣掃描完成：找到 %d / %d 個價格。"
    L["Open the auction house first."] = "請先開啟拍賣場。"
    L["Nothing to scan yet: catch some fish first."] = "還沒有可掃描的物品：請先釣些魚。"
    L["Scanning auction prices of %d item(s)..."] = "正在掃描 %d 件物品的拍賣價格……"
    L["Auction scan stopped: %d of %d price(s) found."] = "拍賣掃描已停止：找到 %d / %d 個價格。"
    L["Auction scan stopped: the auction house does not answer (%d of %d price(s) found). Log out and back in."] =
        "拍賣掃描已停止：拍賣場沒有回應（找到 %d / %d 個價格）。請登出後重新登入。"
    L["The auction house does not answer. Log out and back in to bring it back."] = "拍賣場沒有回應。請登出後重新登入以恢復。"
    L["Auction house not answering"] = "拍賣場沒有回應"

    -- Skill.lua
    L["Apprentice"] = "學徒"
    L["Journeyman"] = "熟手"
    L["Expert"] = "專家"
    L["Artisan"] = "工匠"
    L["Any fishing trainer teaches it (capitals and towns; the minimap can track trainers)."] =
        "任何釣魚訓練師都可以傳授（主城和城鎮；小地圖可以追蹤訓練師）。"
    L["Buy the book \"%s\" from %s in %s, %s."] = "購買書籍《%s》，出售者：%s（%s，%s）。"
    L["Do the quest \"%s\" from %s at %s, %s."] = "完成任務《%s》，任務發布者：%s（%s，%s）。"
    L["%s Fishing needs character level %d."] = "%s釣魚需要角色等級%d。"
    L["Map pin"] = "地圖標記"
    L["Fishing skill capped (%d/%d): learn %s Fishing to go on."] = "釣魚技能已達上限（%d/%d）：請學習%s釣魚以繼續提升。"
    L["You can learn %s Fishing now."] = "現在可以學習%s釣魚了。"
    L["Next rank: %s Fishing, from skill %d."] = "下一級：%s釣魚，技能%d起可學。"
    L["Next rank: %s Fishing, from skill %d and character level %d."] = "下一級：%s釣魚，技能%d且角色等級%d起可學。"
    L["Next rank: %s Fishing, from character level %d."] = "下一級：%s釣魚，角色等級%d起可學。"
    L["Next rank: %s Fishing, ready to learn."] = "下一級：%s釣魚，現在即可學習。"

    -- UI/CopyWindow.lua
    L["Click the text, then Ctrl+A and Ctrl+C to copy."] = "點擊文字，然後按 Ctrl+A 和 Ctrl+C 複製。"

    -- UI/Indicator.lua
    L["Cast"] = "拋竿"
    L["Hook!"] = "收竿！"
    L["Apply lure"] = "上魚餌"
    L["Open"] = "開啟"
    L["No bobber"] = "沒有浮標"
    L["Paused in combat"] = "戰鬥中暫停"
    L["Drag to move. Lock it in the settings."] = "拖曳以移動。可在設定中鎖定。"

    -- UI/Toast.lua
    L["Caught: %s"] = "釣到：%s"
    L["Nothing caught"] = "什麼都沒釣到"

    -- Core/MapPin.lua and its toasts in UI/Toast.lua
    L["The game did not accept the map pin."] = "遊戲未接受地圖標記。"
    L["Map pin: %s. Open the world map to see it."] = "地圖標記：%s。請開啟世界地圖查看。"
    L["Replace your map pin with this place?"] = "用此地點替換你的地圖標記？"
    L["Replace"] = "替換"

    -- UI/StatsFrame.lua
    L["Pin"] = "標記"
    L["Time fishing"] = "釣魚時間"
    L["Time casting"] = "拋竿時間"
    L["Casts"] = "拋竿次數"
    L["Cut short"] = "中途中斷"
    L["Catches"] = "漁獲"
    L["Catches per hour"] = "每小時漁獲"
    L["Value"] = "價值"
    L["Gold per hour"] = "每小時金幣"
    L["OneKeyFishing - Statistics"] = "OneKeyFishing - 統計"
    L["Session"] = "本次"
    L["This zone"] = "此區域"
    L["All time"] = "全部"
    L["Best catches (all time)"] = "最佳漁獲（全部）"
    L["Best catches (this session)"] = "最佳漁獲（本次）"
    L["Quality"] = "品質"
    L["Rarity"] = "稀有度"
    L["Nothing caught this session yet."] = "本次尚未釣到任何東西。"
    L["Pieces caught: %d"] = "釣到數量：%d"
    L["Value when caught: %s"] = "釣到時的價值：%s"
    L["Per piece: %s"] = "每件：%s"
    L["Fold to the session"] = "摺疊為本次"
    L["Unfold the window"] = "展開視窗"
    L["%dk"] = "%d千"
    L["Zones (all time)"] = "區域（全部）"
    L["Reset session"] = "重置本次"
    L["Reset the fishing statistics of this session?"] = "要重置本次的釣魚統計嗎？"
    L["Reset all"] = "全部重置"
    L["Delete ALL fishing statistics of this character?"] = "要刪除此角色的所有釣魚統計嗎？"
    L["Scan auction prices"] = "掃描拍賣價格"
    L["Fishing skill: %d/%d %s%s"] = "釣魚技能：%d/%d %s%s"
    L["(+%d this session)"] = "（本次 +%d）"
    L["Fishing is not learned."] = "尚未學會釣魚。"
    L["Values: higher of vendor and auction price (scanned %s)"] = "價值：取商人價與拍賣價較高者（掃描於 %s）"
    L["%dm"] = "%d分"
    L["%dh %02dm"] = "%d小時%02d分"
    L["Values: vendor price (scan the auction house for market prices)"] = "價值：商人價（掃描拍賣場以取得市場價格）"
    L["%d catches, %s"] = "%d 次漁獲，%s"
    L["1 catch, %s"] = "1 次漁獲，%s"
    L["No catches yet."] = "尚無漁獲。"
    L["Time"] = "時間"
    L["Results"] = "成果"
    L["Money"] = "金錢"
    L["Refresh"] = "重新整理"
    L["Time in fishing mode. Paused while AFK if that option is on."] = "釣魚模式中的時間。若開啟該選項，暫離時會暫停計時。"
    L["Time with the bobber in the water."] = "浮標在水中的時間。"
    L["Fishing casts made in fishing mode."] = "在釣魚模式中的拋竿次數。"
    L["Casts that brought loot."] = "有收穫的拋竿。"
    L["Casts the game ended without loot: no fish hooked, or the line ran out. Not those you cut short."] =
        "遊戲結束且沒有收穫的拋竿：沒有魚上鉤，或釣線一直放到時間結束。你自行中斷的拋竿計入「中途中斷」。"
    L["Casts you ended before the game did: a recast, a step, another spell."] = "你在遊戲結束前自行中斷的拋竿：重新拋竿、移動或施放其他法術。"
    L["Catches per hour of fishing time. Updated with every cast and with Refresh."] =
        "每小時釣魚時間的漁獲數。每次拋竿及按下重新整理時更新。"
    L["Items caught, at the higher of vendor and auction price; with few lots listed, the vendor price."] =
        "釣到的物品價值，取商人價與拍賣價較高者；掛單少時用商人價。"
    L["Each catch keeps the price of the moment it was caught."] =
        "每次漁獲保留釣到時的價格。"
    L["Waiting for a fresh auction price (up to 7 days): %d"] =
        "等待新的拍賣價格（最多7天）：%d"
    L["Value per hour of fishing time. Updated with every cast and with Refresh."] =
        "每小時釣魚時間的價值。每次拋竿及按下重新整理時更新。"

    -- UI/CatchHere.lua and the tabs of UI/StatsFrame.lua
    L["Statistics"] = "統計"
    L["What can be caught here"] = "這裡能釣到什麼"
    L["Skill: Up to %d"] = "技能：至%d"
    L["Skill: All"] = "技能：全部"
    L["Up to %d"] = "至%d"
    L["Up to %d (yours)"] = "至%d（你的）"
    L["All (%d+)"] = "全部（%d+）"
    L["All (%d+) (yours)"] = "全部（%d+）（你的）"
    L["Catches with skill up to %d."] = "技能不超過%d的漁獲。"
    L["Catches with any skill."] = "任意技能的漁獲。"
    L["Misses only with skill %s."] = "空竿僅計技能%s。"
    L["Nothing caught: little data"] = "什麼都沒釣到：資料不足"
    L["Source: %s"] = "來源：%s"
    L["All"] = "全部"
    L["Only mine"] = "僅限我的"
    L["%d catches"] = "%d 次漁獲"
    L["1 catch"] = "1 次漁獲"
    L["Nothing caught: %s"] = "什麼都沒釣到：%s"
    L["Numbers for the whole map: few catches at this spot."] = "整張地圖的數據：此處漁獲太少。"
    L["Little data"] = "資料不足"
    L["Nothing has been caught here yet."] = "這裡還沒有釣到過東西。"
    L["and %d more"] = "還有 %d 項"
    L["No bundled data in this version: only your own catches are shown."] = "此版本沒有內建資料：只顯示你自己的漁獲。"
    L["No bundled data in this version."] = "此版本沒有內建資料。"
    L["The game does not show this place on the map."] = "遊戲沒有在地圖上顯示這個地方。"
    L["Item"] = "物品"
    L["Chance"] = "機率"
    L["Per catch"] = "每次"
    L["Price"] = "價格"


    -- Prices (the few-lots mark in both tabs)
    L["few lots"] = "掛單少"
    L["Auction price (OneKeyFishing): %s (few lots)"] = "拍賣價格（OneKeyFishing）：%s（掛單少）"
    L["Auction price (OneKeyFishing): %s"] = "拍賣價格（OneKeyFishing）：%s"

    -- Debug.lua
    L["OneKeyFishing - debug report"] = "OneKeyFishing - 除錯報告"

    -- UI/Settings.lua
    L["Auto loot while fishing"] = "釣魚時自動拾取"
    L["Show the interact icon over the bobber"] = "在浮標上顯示互動圖示"
    L["Leave fishing mode when attacked"] = "受到攻擊時離開釣魚模式"
    L["Equip fishing pole and fishing gear"] = "裝備魚竿與釣魚裝備"
    L["Apply lures automatically"] = "自動上魚餌"
    L["Open clams and fished containers"] = "開啟蚌殼與釣到的容器"
    L["Show the action indicator and cast timer"] = "顯示動作提示與拋竿計時"
    L["Lock the indicator position"] = "鎖定提示位置"
    L["Show catch notifications"] = "顯示漁獲通知"
    L["Show session fishing time under the indicator"] = "在提示下方顯示本次釣魚時間"
    L["Open the compact statistics with fishing mode"] = "進入釣魚模式時開啟精簡統計"
    L["Pause the fishing timer while AFK"] = "暫離時暫停釣魚計時"
    L["Remind me about the next Fishing rank"] = "提醒下一級釣魚"
    L["Use auction prices for catch value"] = "以拍賣價格計算漁獲價值"
    L["Zoom the camera while fishing"] = "釣魚時拉近鏡頭"
    L["Show the minimap button"] = "顯示小地圖按鈕"
    L["not bound"] = "未綁定"
    L["Keys"] = "按鍵"
    L["Change them in Options -> Keybindings -> OneKeyFishing."] =
        "可在 選項 -> 按鍵設定 -> OneKeyFishing 中更改。"
    L["WoW names punctuation keys (' ; [ , .) by keyboard language: bind them in both slots, once per language."] =
        "魔獸世界依鍵盤語言命名標點按鍵 (' ; [ , .)：請使用兩個綁定欄位，每種語言各綁定一次。"
    L["Features"] = "功能"
    L["Auto loot, bobber icon and gear changes apply the next time you enter fishing mode."] =
        "自動拾取、浮標圖示與裝備變更會在下次進入釣魚模式時生效。"
    L["Camera distance while fishing:"] = "釣魚時的鏡頭距離："
    L["Actions"] = "操作"
    L["Debug report"] = "除錯報告"
    L["Open statistics"] = "開啟統計"
    L["Reset indicator position"] = "重置提示位置"
    L["Fishing action: %s      Toggle fishing mode: %s"] = "釣魚動作：%s      切換釣魚模式：%s"
    L["Remove"] = "移除"
    L["Fishing gear"] = "釣魚裝備"
    L["Fishing pole"] = "魚竿"
    L["Use the best pole automatically"] = "自動使用最好的魚竿"
    L["Add an item"] = "加入物品"
    L["Your items"] = "你的物品"
    L["Add all"] = "全部加入"
    L["Lure hat"] = "魚餌帽"
    L["Slot taken by %s"] = "欄位已被%s佔用"
    L["No fishing gear in your bags."] = "背包中沒有釣魚裝備。"
    L["Add an item from Your items above, or Alt+Click it in your bags when this window is closed."] =
        "從上方的「你的物品」加入物品，或關閉此視窗後在背包中 Alt+點擊該物品。"
    L["Alt+Click it again to remove it. You can also type an item's name."] = "再次 Alt+點擊即可移除。也可以輸入物品名稱。"
    L["Add an item from Your items above, or type its name. Remove it with Remove in the list."] =
        "從上方的「你的物品」加入物品，或輸入其名稱。在清單中點擊「移除」即可移除。"
    L["Alt+Click items to add or remove fishing gear"] = "Alt+點擊物品以加入或移除釣魚裝備"
    L["Item not found. Check the name, or Alt+Click the item in your bags."] =
        "找不到物品。請檢查名稱，或在背包中 Alt+點擊該物品。"
    L["Item not found. Check the name."] = "找不到物品。請檢查名稱。"
    L["Add"] = "加入"
    L["Added %d item(s)."] = "已加入 %d 件物品。"
    L["No new items with a fishing bonus found."] = "沒有找到新的釣魚加成物品。"
    L["Extra fishing gear"] = "額外釣魚裝備"
    L["No items yet."] = "尚無物品。"
    L["Chosen: %s (+%d)"] = "已指定：%s (+%d)"
    L["Automatic, best in your bags: %s (+%d)"] = "自動，背包中最好的：%s (+%d)"
    L["Automatic: no fishing pole in your bags."] = "自動：背包中沒有魚竿。"
    L["Settings cannot be opened in combat."] = "戰鬥中無法開啟設定。"
    L["Settings panel is not available in this client."] = "此用戶端無法使用設定面板。"
    L["Language:"] = "語言："
    L["Interface language"] = "介面語言"
    L["Game client language"] = "遊戲用戶端語言"
    L["Korean and Chinese may show as squares on a game client in another language."] =
        "在其他語言的遊戲用戶端上，韓文與中文可能會顯示為方塊。"
    L["Pick English to get a readable interface back."] = "選擇 English 即可恢復可讀的介面。"
    L["The language changes after reloading the interface."] = "重新載入介面後才會變更語言。"
    L["Reload now"] = "立即重新載入"
    L["Later"] = "稍後"
    L["Yes"] = "是"
    L["No"] = "否"
    L["Cancel"] = "取消"

    -- UI/ItemHooks.lua
    L["OneKeyFishing: fishing gear (Alt+Click to remove)"] = "OneKeyFishing：釣魚裝備（Alt+點擊移除）"
    L["OneKeyFishing: fishing gear"] = "OneKeyFishing：釣魚裝備"
    L["OneKeyFishing: Alt+Click to add to fishing gear"] = "OneKeyFishing：Alt+點擊加入釣魚裝備"

    -- UI/Minimap.lua
    L["Pin: next Fishing rank"] = "標記：下一級釣魚"
    L["Leave fishing mode"] = "離開釣魚模式"
    L["Enter fishing mode"] = "進入釣魚模式"
    L["Settings"] = "設定"
    L["Fishing mode: %s"] = "釣魚模式：%s"
    L["Fishing skill: %d/%d %s"] = "釣魚技能：%d/%d %s"
    L["Session: %d catches, %s"] = "本次：%d 次漁獲，%s"
    L["Session: 1 catch, %s"] = "本次：1 次漁獲，%s"
    L["Fishing key:"] = "釣魚鍵："
    L["Toggle mode key:"] = "切換模式鍵："
    L["How to use: press the toggle key, then the fishing key to cast,"] = "使用方法：按下切換鍵，再按釣魚鍵拋竿，"
    L["and the same key again when the bobber splashes."] = "浮標濺起水花時再按同一個鍵。"
    L["Alt+Click items in your bags to add fishing gear."] = "在背包中 Alt+點擊物品即可加入釣魚裝備。"
    L["Left-click: toggle fishing mode"] = "左鍵：切換釣魚模式"
    L["Shift+Left-click: statistics"] = "Shift+左鍵：統計"
    L["Right-click: menu"] = "右鍵：選單"
    L["Drag: move this button"] = "拖曳：移動此按鈕"

    -- Share.lua
    L["OneKeyFishing now shares your catches under a random ID with your guild, group and friends who use it."] =
        "OneKeyFishing 現在會以隨機 ID 與使用本插件的公會成員、隊友和好友分享你的漁獲。"
    L["No character names are sent, but the players you exchange with can tell which ID is yours."] =
        "不會傳送角色名稱，但與你交換資料的玩家可以知道哪個 ID 是你的。"
    L["Turn it off in Options -> AddOns -> OneKeyFishing -> Shared database."] =
        "可在 選項 -> 插件 -> OneKeyFishing -> 共享資料庫 中關閉。"
    L["Got it"] = "知道了"
    L["Shared database"] = "共享資料庫"
    L["Shared catch database is off"] = "共享漁獲資料庫已關閉"
    L["Waiting for you to read the notice"] = "等待你閱讀說明"
    L["Exchange unavailable: the game refuses addon messages"] = "無法交換：遊戲拒絕插件訊息"
    L["Exchange paused: in combat"] = "交換已暫停：戰鬥中"
    L["Exchange paused: in an instance"] = "交換已暫停：在副本中"
    L["Exchange paused: loading screen"] = "交換已暫停：載入畫面"
    L["Exchange paused: the game restricts addon messages here"] = "交換已暫停：遊戲在此限制插件訊息"
    L["Exchange paused: the game asked to slow down"] = "交換已暫停：遊戲要求放慢速度"
    L["Nobody to exchange with right now"] = "目前沒有可交換的對象"
    L["Exchange: %d players, %s ago"] = "交換：%d 名玩家，%s前"
    L["Exchange: 1 player, %s ago"] = "交換：1 名玩家，%s前"
    L["Exchange: waiting for the first exchange"] = "交換：等待第一次交換"
    L["Bundled data: version %d, %d places"] = "內建資料：版本 %d，%d 個地點"
    L["Records held: %d, %d places"] = "保存的紀錄：%d 筆，%d 個地點"
    L["Players heard in the last hour: guild %d, group %d, friends %d, Battle.net %d"] =
        "過去一小時聽到的玩家：公會 %d，隊伍 %d，好友 %d，Battle.net %d"
    L["Players exchanged with in the last hour: %d"] = "過去一小時交換過的玩家：%d"
    L["Last exchange: %s ago"] = "上次交換：%s前"
    L["Last exchange: none yet"] = "上次交換：尚無"
    L["Traffic in the last hour: %d KB"] = "過去一小時流量：%d KB"

    -- UI/Settings.lua: the Shared database page
    L["Use the shared catch database"] = "使用共享漁獲資料庫"
    L["Your catches (items, counts, map cells, the average spot you fish from) are shared under a random ID."] =
        "你的漁獲（物品、數量、地圖格子、你釣魚的平均位置）會以隨機 ID 分享。"
    L["They go to addon users in your guild, group and friends list. No names or gear."] =
        "資料會傳給你的公會、隊伍和好友名單中的插件使用者。不含名稱或裝備。"
    L["The players you exchange with can tell which ID is yours."] = "與你交換資料的玩家可以知道哪個 ID 是你的。"
    L["Turned off: nothing is sent or received, and other players' data is not counted."] =
        "關閉時：不傳送也不接收任何資料，其他玩家的資料也不計入。"

    -- UI/CatchHere.lua: other players' catches
    L["%d catches from %d players"] = "%d 次漁獲，來自 %d 名玩家"

    -- UI/CatchHere.lua: items the game client does not know yet (part 3)
    L["Unknown item"] = "未知物品"
    L["The game has not shown this item yet."] = "遊戲尚未顯示此物品。"
    L["Reported by %d players on this map"] = "此地圖上有 %d 名玩家回報"
    L["In the bundled data"] = "在內建資料中"
    L["Item ID: %d"] = "物品 ID：%d"

    -- Channel.lua: the hidden public channel (part 3)
    L["OneKeyFishing left its hidden channel to free a chat channel slot. Try joining again."] =
        "OneKeyFishing 已離開其隱藏頻道，以空出一個聊天頻道位置。請再試一次。"

    -- UI/Settings.lua: the public channel (part 3)
    L["Use the public channel"] = "使用公開頻道"
    L["With the public channel on, they also go to every other addon user, through a hidden chat channel."] =
        "開啟公開頻道後，資料也會透過隱藏的聊天頻道傳給其他所有插件使用者。"
    L["Anyone who joins that channel by its name can see which characters in it use the addon."] =
        "任何以名稱加入該頻道的人，都能看到頻道中哪些角色使用本插件。"

    -- Share.lua: the public channel (part 3)
    L["OneKeyFishing now shares your catches under a random ID with other players who use it."] =
        "OneKeyFishing 現在會以隨機 ID 與其他使用本插件的玩家分享你的漁獲。"
    L["It reaches your guild, group and friends, and anyone else through a hidden chat channel."] =
        "資料會傳給你的公會、隊伍和好友，也會透過隱藏的聊天頻道傳給其他任何人。"
    L["Public channel: in use"] = "公開頻道：使用中"
    L["Public channel: in use (fallback channel %d)"] = "公開頻道：使用中（備用頻道 %d）"
    L["Public channel: off"] = "公開頻道：關閉"
    L["Public channel: no free chat channel slot"] = "公開頻道：沒有空的聊天頻道位置"
    L["Public channel: locked or refused by the game"] = "公開頻道：已鎖定或遭遊戲拒絕"
    L["Public channel: you left it, back at the next login"] = "公開頻道：你已離開，下次登入時會再加入"
    L["Public channel: waiting"] = "公開頻道：等待中"
    L["Players heard in the last hour: guild %d, group %d, friends %d, Battle.net %d, channel %d"] =
        "過去一小時聽到的玩家：公會 %d，隊伍 %d，好友 %d，Battle.net %d，頻道 %d"

    -- Catalog.lua: the catch catalog (part 4)
    L["Unknown zone (%d)"] = "未知區域 (%d)"

    -- Catalog.lua: spots
    L["%s (%s)"] = "%s（%s）"
    L["No exact spot"] = "無確切地點"

    -- UI/CatalogTab.lua, UI/StatsFrame.lua, UI/CatchHere.lua: the catch catalog (part 4)
    L["Catch catalog"] = "漁獲目錄"
    L["Search by item name"] = "依物品名稱搜尋"
    L["Zones: %d"] = "區域：%d"
    L["Back"] = "返回"
    L["Place"] = "地點"
    L["Skill"] = "技能"
    L["Counting the catch..."] = "正在統計漁獲..."
    L["Nothing has been caught yet."] = "尚未釣到任何東西。"
    L["The catalog fills with your catches, the bundled data and, with sharing on, other players' catches."] =
        "目錄會收錄你的漁獲、內建資料，以及開啟分享時其他玩家的漁獲。"
    L["You have not caught anything yet."] = "你尚未釣到任何東西。"
    L["No item matches the search."] = "沒有符合搜尋的物品。"
    L["No data for this item under these filters."] = "在這些篩選條件下沒有此物品的資料。"
    L["Click an item to see where else it is caught."] = "點擊物品以查看還能在哪裡釣到。"

    -- UI/CatalogTab.lua: the map pin (part 4)
    L["Set a map pin here"] = "在此設置地圖標記"

    -- Catalog.lua, UI/ItemHooks.lua, UI/Minimap.lua, UI/Settings.lua: catch chances in tooltips (part 4)
    L["%s (%d players)"] = "%s（%d 名玩家）"
    L["Caught in:"] = "釣獲地點："
    L["Likely catch here:"] = "此處可能釣到："
    L["Show catch chances in tooltips"] = "在滑鼠提示中顯示釣獲機率"

    -- UI/CatchHere.lua, UI/CatalogTab.lua: the Water filter (part 4)
    L["Water: %s"] = "水域：%s"
    L["Everywhere"] = "所有地方"
    L["Open water"] = "開放水域"
    L["Pools"] = "魚群"
    -- Fishing/Sound.lua, UI/Settings.lua, UI/Minimap.lua: the fishing sounds (spec 013)
    L["Sound effects"] = "音效"
    L["Play fishing sounds"] = "播放釣魚音效"
    L["A bell rings when you cast, and a sound plays when you hook."] = "拋竿時響起鈴聲，收竿時播放音效。"
    L["A notification follows when the loot holds an Uncommon or better item."] = "戰利品中有優秀或更高品質的物品時，接著播放提示音。"
    L["Only while fishing mode is on; silent in a fight."] = "僅在釣魚模式中播放；戰鬥中靜音。"
    L["Turn fishing sounds on"] = "開啟釣魚音效"
    L["Turn fishing sounds off"] = "關閉釣魚音效"
    -- UI/Settings.lua: the volume of the fishing sounds (spec 013)
    L["Volume"] = "音量"
    L["%d%%"] = "%d%%"
    -- UI/Settings.lua: game sound in the background while fishing (spec 013)
    L["Fishing sound in the background"] = "背景中的釣魚聲音"
    L["All game sound keeps playing while the game window is in the background."] = "遊戲視窗在背景時，所有遊戲聲音繼續播放。"
    L["Only while fishing mode is on; your own game setting comes back when the mode ends."] =
        "僅在釣魚模式中生效；模式結束後恢復你原本的遊戲設定。"
    -- UI/Settings.lua: the splash focus (spec 013)
    L["Splash focus while fishing"] = "釣魚時突顯水花聲"
    L["Music, ambience and dialog are silenced and sound effects raised, so the bobber's splash stands out."] =
        "音樂、環境音和對話靜音，音效調高，讓浮標的水花聲更清楚。"
    L["Lifted in a fight; everything comes back when fishing mode ends."] = "戰鬥中解除；釣魚模式結束後全部恢復。"
    -- Item kinds (spec 014)
    L["Fish"] = "魚類"
    L["Containers"] = "容器"
    L["Potions & drinks"] = "藥水和飲料"
    L["Reagents & herbs"] = "材料和草藥"
    L["Other"] = "其他"
    L["Trophies"] = "獎盃魚"
    L["Quest"] = "任務物品"
    L["%s (%d/%d)"] = "%s (%d/%d)"
    L["New trophy: %s (%d/%d)"] = "新獎盃魚：%s (%d/%d)"
    L["Best places"] = "最佳地點"
    L["Catalog"] = "目錄"
    L["Level"] = "等級"
    L["No subzone"] = "無子區域"
    L["Safe for me: %s"] = "對我安全：%s"
    L["A town of the Alliance"] = "聯盟的城鎮"
    L["A town of the Horde"] = "部落的城鎮"
    L["Every spot here is in a town of the other faction."] = "這裡的所有釣點都在另一陣營的城鎮中。"
    L["On"] = "開"
    L["Off"] = "關"
    L["Continent: %s"] = "大陸：%s"
    L["Nothing matches the filters."] = "沒有符合篩選條件的結果。"
    L["%d%% of the catch here has no price: the gold may be higher."] = "此處%d%%的漁獲沒有價格：實際金幣可能更高。"
    L["%s: %s chance, %s each, %d%% of the gold"] = "%s：機率%s，每個%s，佔金幣%d%%"
    L["Kinds: All"] = "類別：全部"
    L["Kinds: %d of %d"] = "類別：%d/%d"
    L["The kind filter hides every item."] = "類別篩選隱藏了所有物品。"
    L["The kind filter hides the matches."] = "類別篩選隱藏了符合項目。"
    L["Sort: %s"] = "排序：%s"
    L["Name"] = "名稱"
    L["No price"] = "無價格"

    -- Auctionator as a price source (specs/019-auctionator-prices): Auction.lua, Settings.lua, StatsFrame.lua
    L["Prices come from Auctionator."] = "價格來自 Auctionator。"
    L["Auction prices"] = "拍賣價格"
    L["Take prices from Auctionator"] = "使用 Auctionator 的價格"
    L["Show the Fish tab on the auction house"] = "在拍賣場顯示「魚類」分頁"
    L["The scan stays in the statistics window, the minimap menu and /okf scan."] = "掃描仍可在統計視窗、小地圖選單和 /okf scan 中進行。"
    L["Auctionator is not installed."] = "未安裝 Auctionator。"
    L["This version of Auctionator is not supported."] = "不支援此版本的 Auctionator。"
    L["Auctionator failed this session: the addon's own scan is in use."] = "Auctionator 在本次連線中發生錯誤：改用插件自己的掃描。"
    L["Prices come from the addon's own scan (last scan %s)."] = "價格來自插件自己的掃描（上次掃描：%s）。"
    L["Prices come from the addon's own scan (no scan yet)."] = "價格來自插件自己的掃描（尚未掃描）。"
    L["Auction prices are off: catch values use vendor prices."] = "拍賣價格已關閉：漁獲價值使用商人價。"
    L["Your catches: %d priced by Auctionator, %d by the addon's scan, %d at vendor price, %d without a price."] =
        "你的漁獲：%d 項採用 Auctionator 價格，%d 項採用插件掃描價格，%d 項僅有商人價，%d 項無價格。"
    L["Values: higher of vendor and Auctionator price."] = "價值：取商人價與 Auctionator 價格較高者。"
    L["%d of your catches have no Auctionator price: run its scan."] = "你的漁獲中有 %d 項沒有 Auctionator 價格：請執行它的掃描。"

    -- Camp bonus tag and filter values (specs/020-camp-buffs): Catalog.lua
    L["Fishing Rack bonus"] = "釣魚架加成"
    L["Fishing Hut bonus"] = "釣魚小屋加成"
    L["Bonus catch: comes only with the buff of a Fishing Rack (Uncommon Fishing)."] = "加成漁獲：只有在釣魚架的增益效果（優良釣魚）下才會釣到。"
    L["Bonus catch: comes only with the buff of a Fishing Hut (Rare Fishing)."] = "加成漁獲：只有在釣魚小屋的增益效果（稀有釣魚）下才會釣到。"
    L["Bonus catch: comes only with the buff of a Fishing Rack or a Fishing Hut."] = "加成漁獲：只有在釣魚架或釣魚小屋的增益效果下才會釣到。"
    L["%s with the bonus"] = "加成時 %s"
    L["All catches"] = "全部漁獲"
    L["No camp bonus"] = "無營地加成"
    L["Fishing Rack"] = "釣魚架"
    L["Fishing Hut"] = "釣魚小屋"

    -- The Camp bonus filter button (specs/020-camp-buffs): CatchHere.lua, CatalogTab.lua
    L["Camp bonus"] = "營地加成"
    L["Show the catches made with a camp bonus: the fishing buff of a Fishing Rack or a Fishing Hut by a campfire."] =
        "顯示在營地加成下的漁獲：在營火旁放置的釣魚架或釣魚小屋所給予的釣魚增益效果。"
    L["\"No camp bonus\" also holds older catches for which the bonus is not known."] = "「無營地加成」也包含不知道是否有加成的較早漁獲。"

    -- The camp bonus notices and their setting (specs/020-camp-buffs): Camp.lua, Settings.lua
    L["The Fishing Rack bonus ends in 5 minutes."] = "釣魚架加成將在 5 分鐘後結束。"
    L["The Fishing Rack bonus has ended."] = "釣魚架加成已結束。"
    L["The Fishing Hut bonus ends in 5 minutes."] = "釣魚小屋加成將在 5 分鐘後結束。"
    L["The Fishing Hut bonus has ended."] = "釣魚小屋加成已結束。"
    L["Warn when a camp bonus is ending"] = "營地加成即將結束時提醒"

    -- The camp bonus rows of the statistics (specs/020-camp-buffs): StatsFrame.lua
    L["Casts with a camp bonus"] = "營地加成下的拋竿"
    L["Bonus catches"] = "加成漁獲"

    -- The Camp bonus button and Bonus catches only (spec 020 follow-up): Catalog.lua, CatchHere.lua
    L["Bonus catches only"] = "僅加成漁獲"
    L["Camp bonus: All"] = "營地加成：全部"
    L["Camp bonus: No bonus"] = "營地加成：無"
    L["Camp bonus: Bonus only"] = "營地加成：僅加成"
    L["Camp bonus: Rack"] = "營地加成：釣魚架"
    L["Camp bonus: Hut"] = "營地加成：小屋"
    L["No bonus catch has been recorded here yet."] = "這裡尚未記錄加成漁獲。"
    L["No bonus catch has been recorded yet."] = "尚未記錄加成漁獲。"

    -- Import and export (specs/027-import-export): UI/TransferPage.lua
    L["Import and export"] = "匯入和匯出"
    L["Import"] = "匯入"
    L["Import a string"] = "匯入字串"
    L["Export my data"] = "匯出我的資料"
    L["Move catch data between players without both being online: export it, send the text, import it."] =
        "不需雙方同時在線即可交換釣魚資料：匯出、傳送文字、再匯入。"
    L["Imported data counts even with the shared database off."] = "即使關閉共享資料庫，匯入的資料也會計入。"
    L["Data you imported still counts."] = "匯入的資料仍會計入。"
    L["Preparing..."] = "正在準備..."
    L["Nothing to export yet: catch some fish first."] = "還沒有可匯出的資料：先釣幾條魚吧。"
    L["Your own data is still being prepared: choose Export my data again in a minute."] =
        "你自己的資料仍在準備中：請一分鐘後再次選擇匯出我的資料。"
    L["%d records, %d KB. Press Ctrl+C to copy, then paste it where the other player can read it."] =
        "%d 筆紀錄，%d KB。按 Ctrl+C 複製，然後貼到其他玩家看得到的地方。"
    L["It holds anonymous IDs and catch counts per place, no names."] = "只包含匿名 ID 和各地點的漁獲數，不含名字。"
    L["Importing: %d of %d records checked..."] = "正在匯入：已檢查 %d / %d 筆紀錄..."
    L["Paste a string with Ctrl+V, then press Import."] = "用 Ctrl+V 貼上文字，然後點擊匯入。"
    L["Pasted %d KB. Press Import."] = "已貼上 %d KB。請點擊匯入。"
    L["No catch data found in the text."] = "文字中找不到釣魚資料。"
    L["The text is incomplete: copy the whole string again."] = "文字不完整：請重新複製整段文字。"
    L["This string comes from a newer version of the addon: update OneKeyFishing."] = "此文字來自較新版本的插件：請更新 OneKeyFishing。"
    L["The text is damaged: copy the whole string again."] = "文字已損壞：請重新複製整段文字。"
    L["Imported: %d new, %d already known, %d your own, %d refused."] = "已匯入：新 %d 筆，已有 %d 筆，自己的 %d 筆，拒絕 %d 筆。"

    -- The Luremaster switch and its tooltip line (spec 028): Catalog.lua
    L["Luremaster: Off"] = "誘餌大師：關"
    L["Luremaster: Rank 1"] = "誘餌大師：等級1"
    L["Luremaster: Rank 2"] = "誘餌大師：等級2"
    L["Without Luremaster: %s, with rank %d: %s"] = "無誘餌大師：%s，等級%d：%s"

    -- The Luremaster button's menu and tooltip (spec 028): CatchHere.lua
    L["Rank %d"] = "等級%d"
    L["Rank %d (yours)"] = "等級%d（你的）"
    L["Adds the extra fish of the Luremaster talent at the chosen rank to the chances, pieces and gold per hour."] =
        "把所選等級的誘餌大師天賦帶來的額外魚計入機率、數量和每小時金幣。"

    -- The Luremaster rows of the statistics (spec 028): StatsFrame.lua
    L["Luremaster extra fish"] = "誘餌大師額外的魚"
    L["Luremaster value"] = "誘餌大師價值"
    L["Extra pieces the Luremaster talent brought."] = "誘餌大師天賦多帶來的數量。"
    L["Value of the extra pieces of the Luremaster talent."] = "誘餌大師天賦額外數量的價值。"

    -- The Luremaster notice and its setting (spec 028): Fishing/Luremaster.lua, Settings.lua
    L["Luremaster works only with a lure on the pole, and there is none in your bags."] = "誘餌大師只在魚竿上有魚餌時生效，而你的背包裡沒有魚餌。"
    L["Warn when Luremaster has no lure"] = "誘餌大師沒有魚餌時提醒"

    -- The notifications page, the toasts' place and the warning sound (spec 034): Settings.lua, Toast.lua
    L["Notifications"] = "通知"
    L["Warnings"] = "警告"
    L["Show a notice when nothing is caught"] = "什麼都沒釣到時顯示通知"
    L["Show a notice for a new trophy"] = "釣到新獎盃魚時顯示通知"
    L["Fishing sounds: %s. Warning sound: %s."] = "釣魚音效：%s。警告音：%s。"
    L["Position"] = "位置"
    L["Move notifications"] = "移動通知"
    L["Drag to place the notifications."] = "拖曳以放置通知。"
    L["A notice"] = "一般通知"
    L["Good news"] = "好消息"
    L["A warning"] = "警告通知"
    L["Done"] = "完成"
    L["Reset"] = "重置"
    L["Notifications cannot be moved in combat."] = "戰鬥中無法移動通知。"
    L["Play a sound with warnings"] = "警告時播放音效"
    L["Red warnings (skill cap, camp bonus, Luremaster) play the game's warning sound. Silent in a fight."] =
        "關於技能上限、營地加成或誘餌大師的紅色通知會播放遊戲的警告音。戰鬥中靜音。"
    L["now"] = "現在"
    L["in %d d"] = "%d天後"
    L["in %d d %d h"] = "%d天%d小時後"
    L["in %d h"] = "%d小時後"
    L["in %d h %d min"] = "%d小時%d分鐘後"
    L["in %d min"] = "%d分鐘後"
    L["Extravaganza"] = "釣魚大賽"
    L["Stranglethorn Fishing Extravaganza %s"] = "荊棘谷釣魚大賽：%s"
    L["The Extravaganza has begun"] = "釣魚大賽開始了"
    L["The first winner is announced"] = "第一位獲勝者已公布"
    L["The schools are gone; Riggle Bassbait takes fish until %s"] = "魚群已消失；里格·巴斯拜特收魚至%s"
    L["Master Angler"] = "釣魚大師"
    L["Tastyfish %d/%d"] = "可口魚 %d/%d"
    L["Bring them to Riggle"] = "交給里格"
    L["~%s to 40"] = "距40條~%s"
    L["%s left"] = "剩餘%s"
    L["Riggle Bassbait"] = "里格·巴斯拜特"
    L["40 Speckled Tastyfish: bring them to Riggle Bassbait"] = "40條斑點可口魚：交給里格·巴斯拜特"
    L["Master Angler until %s"] = "釣魚大師，至%s"
    L["The realm's time is not known yet"] = "伺服器時間尚不可知"
    L["Next contest: %s (%s)"] = "下次大賽：%s（%s）"
    L["Extravaganza: %s"] = "釣魚大賽：%s"
    L["The contest is on: %s left"] = "大賽進行中：剩餘%s"
    L["Extravaganza: on, %s left"] = "釣魚大賽：進行中，剩餘%s"
    L["Extravaganza: turn in until %s"] = "釣魚大賽：繳交截止%s"
    L["Fishing %d or more keeps the fish from escaping."] = "釣魚技能%d或以上可防止魚逃脫。"
    L["Restart the game to finish the update."] = "請重新啟動遊戲以完成更新。"
    L["Fishing skill %d"] = "釣魚技能%d"
    L["No Fishing skill"] = "沒有釣魚技能"
    L["A fishing pole"] = "魚竿"
    L["Buy a fishing pole from a fishing supplier"] = "向漁具商人購買魚竿"
    L["Lures: %d"] = "魚餌：%d"
    L["Bring lures: they raise the catch"] = "帶上魚餌：可提高漁獲"
    L["Free bag slots: %d"] = "背包空位：%d"
    L["Free at least %d bag slots"] = "至少騰出%d個背包空位"
    L["Stranglethorn Fishing Extravaganza"] = "荊棘谷釣魚大賽"
    L["Contest"] = "大賽"
    L["Guide"] = "指南"
    L["Preparation"] = "準備"
    L["Where to fish"] = "釣魚地點"
    L["Tastyfish"] = "可口魚"
    L["No contest data yet"] = "尚無大賽資料"
    L["Speckled Tastyfish on the contest map: %d"] = "大賽地圖上的斑點可口魚：%d"
    L["Rare fish in the bags: %s"] = "背包中的稀有魚：%s"
    L["Winners heard on your layer: %d"] = "在你的位面聽到的獲勝者：%d"
    L["Jang"] = "張"
    L["Fishbot 5000"] = "釣魚機器人5000"
    L["takes the 40 Speckled Tastyfish"] = "收取40條斑點可口魚"
    L["trades the coins for prizes"] = "用硬幣兌換獎品"
    L["takes the rare fish"] = "收取稀有魚"
    L["Rules"] = "規則"
    L["Catch 40 Speckled Tastyfish and bring them to Riggle Bassbait in Booty Bay."] = "釣到40條斑點可口魚，交給藏寶海灣的里格·巴斯拜特。"
    L["The first 250 players of each game mode win."] = "每種遊戲模式的前250名玩家獲勝。"
    L["The schools show along the coast of Stranglethorn Vale on Sundays, 14:00 to 16:00 realm time."] =
        "每週日伺服器時間14:00至16:00，魚群出現在荊棘谷海岸。"
    L["Riggle takes fish one hour longer. The Tastyfish expire after 4 hours."] = "里格多收一小時魚。可口魚4小時後過期。"
    L["Bring lures, set your Hearthstone in Booty Bay and free a few bag slots."] = "帶上魚餌，將爐石綁定在藏寶海灣，並騰出幾個背包空位。"
    L["The coast has monsters, and on a PvP game mode other players."] = "海岸有怪物，在PvP遊戲模式中還有其他玩家。"
    L["A farther camera shows more of the water: click %s or type %s."] = "更遠的鏡頭能看到更多水面：點擊%s或輸入%s。"
    L["Water walking takes you to the schools on the water: %s."] = "水上行走能帶你走到水面上的魚群旁：%s。"
    L["Farther camera"] = "更遠的鏡頭"
    L["Default camera"] = "預設鏡頭"
    L["Rare fish"] = "稀有魚"
    L["A rare contest fish can bite at the schools; Fishbot 5000 trades it for a reward."] =
        "魚群中可能釣到稀有的大賽魚；釣魚機器人5000會用獎勵交換。"
    L["Rewards"] = "獎勵"
    L["The winner gets the Arcanite Fishing Pole, an Extravagant Extravaganza Coin and a title."] =
        "獲勝者獲得奧金魚竿、一枚奢華大賽硬幣和一個頭銜。"
    L["Jang trades the coins for prizes and coin bags."] = "張用硬幣兌換獎品和硬幣袋。"
    L["Rare fish and their rewards"] = "稀有魚及其獎勵"
    L["The winner's rewards, Jang's prizes and coin bags"] = "獲勝者獎勵、張的獎品和硬幣袋"
    L["Where the NPCs stand"] = "NPC位置"
    L["Rare fish: %s! Fishbot 5000 gives %s for it. Expires in 4 h"] = "稀有魚：%s！釣魚機器人5000會用%s交換。4小時後過期"
    L["Rare fish: %s! Expires in 4 h"] = "稀有魚：%s！4小時後過期"
    L["You are this week's Master Angler!"] = "你是本週的釣魚大師！"
    L["Extravaganza helper"] = "釣魚大賽助手"
    L["Notices, the Tastyfish counter, the pin on Riggle and the catch areas of the Sunday contest."] =
        "週日大賽的通知、可口魚計數、里格標記和捕獲區域。"
    L["The window and /okf event work with the helper off too."] = "關閉助手後，視窗和/okf event仍可使用。"
    L["Notices before the start"] = "開始前的通知"
    L["A day, an hour, 30 minutes and 5 minutes before the start."] = "開始前一天、一小時、30分鐘和5分鐘。"
    L["Notices during the contest"] = "大賽期間的通知"
    L["The start, the first winner and the end."] = "開始、第一位獲勝者和結束。"
    L["Show the Tastyfish counter under the indicator"] = "在指示器下方顯示可口魚計數"
    L["During the contest in Stranglethorn Vale."] = "在荊棘谷的大賽期間。"
    L["Show the Tastyfish counter in the compact statistics"] = "在精簡統計中顯示可口魚計數"
    L["During the contest in Stranglethorn Vale, and the title's end while it lasts."] = "在荊棘谷的大賽期間，以及頭銜有效時的結束時間。"
    L["Pin Riggle at 40"] = "滿40條時標記里格"
    L["Once per contest, when the bags first hold 40 Speckled Tastyfish."] = "每場大賽一次，背包中首次有40條斑點可口魚時。"
    L["Show catch areas on the maps"] = "在地圖上顯示捕獲區域"
    L["Where players of the addon caught Speckled Tastyfish, on the world map and the minimap:"] =
        "插件玩家釣到斑點可口魚的地方，顯示在世界地圖和小地圖上："
    L["Green: the most"] = "綠色：最多"
    L["Yellow: many"] = "黃色：很多"
    L["Orange: some"] = "橙色：一些"
    L["Red: few"] = "紅色：很少"
    L["Paler: from one player only"] = "較淡：僅來自一名玩家"
    L["On contest day"] = "大賽當天"
    L["Always"] = "總是"
    L["Sunday"] = "星期日"
    L["Monday"] = "星期一"
    L["Tuesday"] = "星期二"
    L["Wednesday"] = "星期三"
    L["Thursday"] = "星期四"
    L["Friday"] = "星期五"
    L["Saturday"] = "星期六"
    L["%d:%02d AM"] = "上午%d:%02d"
    L["%d:%02d PM"] = "下午%d:%02d"

    -- Fishing pools (spec 040)
    L["Fishing pools"] = "魚群"
    L["Fishing pool notices"] = "魚群通知"
    L["Hover a fishing pool with the mouse before you cast: its catches are then counted apart."] =
        "拋竿前將滑鼠移到魚群上：其漁獲將分開計算。"
    L["Fishing pool nearby: %s"] = "附近的魚群：%s"
    L["This zone has fishing pools."] = "這個區域有魚群。"
    L["This subzone has fishing pools."] = "這個子區域有魚群。"
    L["This spot has fishing pools."] = "這個地點有魚群。"
    L["Show fishing pools on the maps"] = "在地圖上顯示魚群"
    L["Fishing pools: %d spots"] = "魚群：%d 個地點"
    L["Nearest fishing pool"] = "最近的魚群"
    L["Confirmed by players"] = "已由玩家確認"
    L["Possible spot"] = "可能的地點"
end)
