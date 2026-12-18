-- Simplified Chinese translation. Keys are the English texts of Locales/enUS.lua.
local _, ns = ...

ns.AddTranslation("zhCN", "简体中文", function(L)
    -- Core.lua
    L["Fishing action (cast / hook)"] = "钓鱼动作（抛竿/收竿）"
    L["Toggle fishing mode"] = "切换钓鱼模式"
    L["Your saved data comes from a newer version of OneKeyFishing. Update the addon to avoid problems."] =
        "你的存档数据来自更新版本的 OneKeyFishing。请更新插件以免出现问题。"
    L["Your game client has no translation, so the addon is in English. Others, such as %s, are in /okf config."] =
        "你的游戏客户端没有对应的翻译，因此插件显示为英文。" ..
        "其他语言（例如 %s）可在 /okf config 中选择。"

    -- Gear.lua
    L["Fishing pole set."] = "已设置鱼竿。"
    L["This item cannot be used as fishing gear."] = "该物品不能用作钓鱼装备。"
    L["Already in the list."] = "已在列表中。"
    L["Added."] = "已添加。"
    L["Fishing pole: automatic (best in bags)."] = "鱼竿：自动（背包中最好的）。"
    L["Removed from fishing gear."] = "已从钓鱼装备中移除。"
    L["No fishing pole found in your bags."] = "背包中没有找到鱼竿。"
    L["Not in your bags: %s"] = "不在背包中：%s"
    L["Not in your bags."] = "该物品不在背包中。"
    L["No free bag space to take off %s."] = "背包没有空位，无法卸下%s。"
    L["Fishing mode needs a free bag slot for %s."] = "钓鱼模式需要一个背包空位来放%s。"
    L["an item"] = "一件物品"

    -- Bags.lua
    L["Cannot apply %s, skipping it until fishing mode is turned on again."] =
        "无法使用%s，在再次开启钓鱼模式之前将跳过它。"
    L["Not enough bag space to loot %s. It will be opened again when you free a bag slot."] =
        "背包空间不足，无法拾取%s。腾出背包空位后会再次打开它。"
    L["Cannot open %s, skipping it for this session."] = "无法打开%s，本次游戏中将跳过它。"

    -- Action.lua
    L["You have not learned Fishing."] = "你还没有学会钓鱼。"
    L["No key is bound to 'Fishing action'. Bind one in Options -> Keybindings -> OneKeyFishing."] =
        "“钓鱼动作”没有绑定按键。请在 选项 -> 快捷键 -> OneKeyFishing 中绑定。"

    -- Mode.lua
    L["Cannot enter fishing mode in combat."] = "战斗中无法进入钓鱼模式。"
    L["Cannot enter fishing mode while dead."] = "死亡状态下无法进入钓鱼模式。"
    L["Fishing mode %s."] = "钓鱼模式已%s。"
    L["ON"] = "开启"
    L["OFF"] = "关闭"
    L["Restored game settings from an unfinished fishing session."] = "已恢复上次未正常结束的钓鱼时的游戏设置。"
    L["Fishing mode is off. Press your 'Toggle fishing mode' key first."] = "钓鱼模式未开启。请先按“切换钓鱼模式”键。"
    L["The fishing key is paused in combat."] = "战斗中钓鱼键暂停使用。"
    L["Leaving fishing mode after combat."] = "战斗结束后将退出钓鱼模式。"
    L["Press %s to take your weapons back."] = "按 %s 重新装备武器。"

    -- Auction.lua
    L["Scanning %d/%d"] = "扫描中 %d/%d"
    L["Scan fish prices"] = "扫描鱼价"
    L["Auction scan finished: %d of %d price(s) found."] = "拍卖扫描完成：找到 %d/%d 个价格。"
    L["Open the auction house first."] = "请先打开拍卖行。"
    L["Nothing to scan yet: catch some fish first."] = "还没有可扫描的物品：先去钓点鱼吧。"
    L["Scanning auction prices of %d item(s)..."] = "正在扫描%d件物品的拍卖价格……"
    L["Auction scan stopped: %d of %d price(s) found."] = "拍卖扫描已停止：找到 %d/%d 个价格。"
    L["Auction scan stopped: the auction house does not answer (%d of %d price(s) found). Log out and back in."] =
        "拍卖扫描已停止：拍卖行没有响应（找到 %d/%d 个价格）。请登出后重新登录。"
    L["The auction house does not answer. Log out and back in to bring it back."] = "拍卖行没有响应。请登出后重新登录以恢复。"
    L["Auction house not answering"] = "拍卖行没有响应"

    -- Skill.lua
    L["Apprentice"] = "初级"
    L["Journeyman"] = "中级"
    L["Expert"] = "高级"
    L["Artisan"] = "专家级"
    L["Any fishing trainer teaches it (capitals and towns; the minimap can track trainers)."] =
        "任何钓鱼训练师都可以传授（主城和城镇；小地图可以追踪训练师）。"
    L["Buy the book \"%s\" from %s in %s, %s."] = "购买书籍《%s》，出售者：%s（%s，%s）。"
    L["Do the quest \"%s\" from %s at %s, %s."] = "完成任务《%s》，任务发布者：%s（%s，%s）。"
    L["%s Fishing needs character level %d."] = "%s钓鱼需要角色等级%d。"
    L["Map pin"] = "地图标记"
    L["Fishing skill capped (%d/%d): learn %s Fishing to go on."] = "钓鱼技能已达上限（%d/%d）：请学习%s钓鱼以继续提升。"
    L["You can learn %s Fishing now."] = "现在可以学习%s钓鱼了。"
    L["Next rank: %s Fishing, from skill %d."] = "下一级：%s钓鱼，技能%d起可学。"
    L["Next rank: %s Fishing, from skill %d and character level %d."] = "下一级：%s钓鱼，技能%d且角色等级%d起可学。"
    L["Next rank: %s Fishing, from character level %d."] = "下一级：%s钓鱼，角色等级%d起可学。"
    L["Next rank: %s Fishing, ready to learn."] = "下一级：%s钓鱼，现在即可学习。"

    -- UI/CopyWindow.lua
    L["Click the text, then Ctrl+A and Ctrl+C to copy."] = "点击文本，然后按 Ctrl+A 和 Ctrl+C 复制。"

    -- UI/Indicator.lua
    L["Cast"] = "抛竿"
    L["Hook!"] = "收竿！"
    L["Apply lure"] = "上鱼饵"
    L["Open"] = "打开"
    L["No bobber"] = "无鱼漂"
    L["Paused in combat"] = "战斗中暂停"
    L["Drag to move. Lock it in the settings."] = "拖动以移动。可在设置中锁定。"

    -- UI/Toast.lua
    L["Caught: %s"] = "钓到：%s"
    L["Nothing caught"] = "什么也没钓到"

    -- Core/MapPin.lua and its toasts in UI/Toast.lua
    L["The game did not accept the map pin."] = "游戏未接受地图标记。"
    L["Map pin: %s. Open the world map to see it."] = "地图标记：%s。请打开世界地图查看。"
    L["Replace your map pin with this place?"] = "用此地点替换你的地图标记？"
    L["Replace"] = "替换"

    -- UI/StatsFrame.lua
    L["Pin"] = "标记"
    L["Time fishing"] = "钓鱼时间"
    L["Time casting"] = "抛竿时间"
    L["Casts"] = "抛竿次数"
    L["Cut short"] = "中途中断"
    L["Catches"] = "渔获"
    L["Catches per hour"] = "每小时渔获"
    L["Value"] = "价值"
    L["Gold per hour"] = "每小时金币"
    L["OneKeyFishing - Statistics"] = "OneKeyFishing - 统计"
    L["Session"] = "本次"
    L["This zone"] = "本区域"
    L["All time"] = "总计"
    L["Best catches (all time)"] = "最佳渔获（总计）"
    L["Best catches (this session)"] = "最佳渔获（本次）"
    L["Quality"] = "品质"
    L["Rarity"] = "稀有度"
    L["Nothing caught this session yet."] = "本次尚未钓到任何东西。"
    L["Pieces caught: %d"] = "钓到数量：%d"
    L["Value when caught: %s"] = "钓到时的价值：%s"
    L["Per piece: %s"] = "每件：%s"
    L["Fold to the session"] = "折叠为本次"
    L["Unfold the window"] = "展开窗口"
    L["%dk"] = "%d千"
    L["Zones (all time)"] = "区域（总计）"
    L["Reset session"] = "重置本次"
    L["Reset the fishing statistics of this session?"] = "重置本次的钓鱼统计？"
    L["Reset all"] = "全部重置"
    L["Delete ALL fishing statistics of this character?"] = "删除该角色的全部钓鱼统计？"
    L["Scan auction prices"] = "扫描拍卖价格"
    L["Fishing skill: %d/%d %s%s"] = "钓鱼技能：%d/%d %s%s"
    L["(+%d this session)"] = "（本次 +%d）"
    L["Fishing is not learned."] = "尚未学会钓鱼。"
    L["Values: higher of vendor and auction price (scanned %s)"] = "价值：取商人价格与拍卖价格中较高者（扫描于%s）"
    L["%dm"] = "%d分"
    L["%dh %02dm"] = "%d小时%02d分"
    L["Values: vendor price (scan the auction house for market prices)"] = "价值：商人价格（扫描拍卖行以获取市场价格）"
    L["%d catches, %s"] = "%d次渔获，%s"
    L["1 catch, %s"] = "1次渔获，%s"
    L["No catches yet."] = "还没有渔获。"
    L["Time"] = "时间"
    L["Results"] = "结果"
    L["Money"] = "金钱"
    L["Refresh"] = "刷新"
    L["Time in fishing mode. Paused while AFK if that option is on."] = "处于钓鱼模式的时间。开启相应选项后，暂离时暂停计时。"
    L["Time with the bobber in the water."] = "鱼漂在水中的时间。"
    L["Fishing casts made in fishing mode."] = "在钓鱼模式中的抛竿次数。"
    L["Casts that brought loot."] = "有收获的抛竿。"
    L["Casts the game ended without loot: no fish hooked, or the line ran out. Not those you cut short."] =
        "游戏结束且没有收获的抛竿：没有鱼上钩，或鱼线一直放到时间结束。你自行中断的抛竿计入“中途中断”。"
    L["Casts you ended before the game did: a recast, a step, another spell."] = "你在游戏结束前自行中断的抛竿：重新抛竿、移动或施放其他法术。"
    L["Catches per hour of fishing time. Updated with every cast and with Refresh."] =
        "按钓鱼时间计算的每小时渔获。每次抛竿和点击刷新时更新。"
    L["Items caught, at the higher of vendor and auction price; with few lots listed, the vendor price."] =
        "钓到的物品价值，取商人价格与拍卖价格中较高者；挂单少时用商人价格。"
    L["Each catch keeps the price of the moment it was caught."] =
        "每次渔获保留钓到时的价格。"
    L["Waiting for a fresh auction price (up to 7 days): %d"] =
        "等待新的拍卖价格（最多7天）：%d"
    L["Value per hour of fishing time. Updated with every cast and with Refresh."] =
        "按钓鱼时间计算的每小时价值。每次抛竿和点击刷新时更新。"

    -- UI/CatchHere.lua and the tabs of UI/StatsFrame.lua
    L["Statistics"] = "统计"
    L["What can be caught here"] = "这里能钓到什么"
    L["Skill: Up to %d"] = "技能：至%d"
    L["Skill: All"] = "技能：全部"
    L["Up to %d"] = "至%d"
    L["Up to %d (yours)"] = "至%d（你的）"
    L["All (%d+)"] = "全部（%d+）"
    L["All (%d+) (yours)"] = "全部（%d+）（你的）"
    L["Catches with skill up to %d."] = "技能不超过%d的渔获。"
    L["Catches with any skill."] = "任意技能的渔获。"
    L["Misses only with skill %s."] = "空竿仅计技能%s。"
    L["Nothing caught: little data"] = "什么也没钓到：数据不足"
    L["Source: %s"] = "来源：%s"
    L["All"] = "全部"
    L["Only mine"] = "仅我的"
    L["%d catches"] = "%d次渔获"
    L["1 catch"] = "1次渔获"
    L["Nothing caught: %s"] = "什么也没钓到：%s"
    L["Numbers for the whole map: few catches at this spot."] = "整张地图的数据：此处渔获太少。"
    L["Little data"] = "数据不足"
    L["Nothing has been caught here yet."] = "这里还没有钓到过东西。"
    L["and %d more"] = "还有%d项"
    L["No bundled data in this version: only your own catches are shown."] = "此版本没有内置数据：只显示你自己的渔获。"
    L["No bundled data in this version."] = "此版本没有内置数据。"
    L["The game does not show this place on the map."] = "游戏没有在地图上显示这个地方。"
    L["Item"] = "物品"
    L["Chance"] = "几率"
    L["Per catch"] = "每次"
    L["Price"] = "价格"


    -- Prices (the few-lots mark in both tabs)
    L["few lots"] = "挂单少"
    L["Auction price (OneKeyFishing): %s (few lots)"] = "拍卖价格（OneKeyFishing）：%s（挂单少）"
    L["Auction price (OneKeyFishing): %s"] = "拍卖价格（OneKeyFishing）：%s"

    -- Debug.lua
    L["OneKeyFishing - debug report"] = "OneKeyFishing - 调试报告"

    -- UI/Settings.lua
    L["Auto loot while fishing"] = "钓鱼时自动拾取"
    L["Show the interact icon over the bobber"] = "在鱼漂上方显示互动图标"
    L["Leave fishing mode when attacked"] = "受到攻击时退出钓鱼模式"
    L["Equip fishing pole and fishing gear"] = "装备鱼竿和钓鱼装备"
    L["Apply lures automatically"] = "自动使用鱼饵"
    L["Open clams and fished containers"] = "打开蚌壳和钓到的容器"
    L["Show the action indicator and cast timer"] = "显示动作指示器和抛竿计时条"
    L["Lock the indicator position"] = "锁定指示器位置"
    L["Show catch notifications"] = "显示渔获提示"
    L["Show session fishing time under the indicator"] = "在指示器下方显示本次钓鱼时间"
    L["Open the compact statistics with fishing mode"] = "进入钓鱼模式时打开精简统计"
    L["Pause the fishing timer while AFK"] = "暂离时暂停钓鱼计时"
    L["Remind me about the next Fishing rank"] = "提醒下一级钓鱼"
    L["Use auction prices for catch value"] = "用拍卖价格计算渔获价值"
    L["Zoom the camera while fishing"] = "钓鱼时调整镜头距离"
    L["Show the minimap button"] = "显示小地图按钮"
    L["not bound"] = "未绑定"
    L["Keys"] = "按键"
    L["Change them in Options -> Keybindings -> OneKeyFishing."] =
        "可在 选项 -> 快捷键 -> OneKeyFishing 中更改。"
    L["WoW names punctuation keys (' ; [ , .) by keyboard language: bind them in both slots, once per language."] =
        "魔兽世界按键盘语言命名标点键（' ; [ , .）：请在两个栏位中各绑定一次，每种语言一次。"
    L["Features"] = "功能"
    L["Auto loot, bobber icon and gear changes apply the next time you enter fishing mode."] =
        "自动拾取、鱼漂图标和装备更改将在下次进入钓鱼模式时生效。"
    L["Camera distance while fishing:"] = "钓鱼时的镜头距离："
    L["Actions"] = "操作"
    L["Debug report"] = "调试报告"
    L["Open statistics"] = "打开统计"
    L["Reset indicator position"] = "重置指示器位置"
    L["Fishing action: %s      Toggle fishing mode: %s"] = "钓鱼动作：%s      切换钓鱼模式：%s"
    L["Remove"] = "移除"
    L["Fishing gear"] = "钓鱼装备"
    L["Fishing pole"] = "鱼竿"
    L["Use the best pole automatically"] = "自动使用最好的鱼竿"
    L["Add an item"] = "添加物品"
    L["Your items"] = "你的物品"
    L["Add all"] = "全部添加"
    L["Lure hat"] = "鱼饵帽"
    L["Slot taken by %s"] = "栏位已被%s占用"
    L["No fishing gear in your bags."] = "背包中没有钓鱼装备。"
    L["Add an item from Your items above, or Alt+Click it in your bags when this window is closed."] =
        "从上方的“你的物品”中添加物品，或关闭此窗口后在背包中 Alt+点击 该物品。"
    L["Alt+Click it again to remove it. You can also type an item's name."] = "再次 Alt+点击 即可移除。也可以输入物品名称。"
    L["Add an item from Your items above, or type its name. Remove it with Remove in the list."] =
        "从上方的“你的物品”中添加物品，或输入其名称。在列表中点击“移除”即可移除。"
    L["Alt+Click items to add or remove fishing gear"] = "Alt+点击 物品以添加或移除钓鱼装备"
    L["Item not found. Check the name, or Alt+Click the item in your bags."] =
        "未找到物品。请检查名称，或在背包中 Alt+点击 该物品。"
    L["Item not found. Check the name."] = "未找到物品。请检查名称。"
    L["Add"] = "添加"
    L["Added %d item(s)."] = "已添加%d件物品。"
    L["No new items with a fishing bonus found."] = "没有找到新的带钓鱼加成的物品。"
    L["Extra fishing gear"] = "其他钓鱼装备"
    L["No items yet."] = "还没有物品。"
    L["Chosen: %s (+%d)"] = "已选定：%s（+%d）"
    L["Automatic, best in your bags: %s (+%d)"] = "自动，背包中最好的：%s（+%d）"
    L["Automatic: no fishing pole in your bags."] = "自动：背包中没有鱼竿。"
    L["Settings cannot be opened in combat."] = "战斗中无法打开设置。"
    L["Settings panel is not available in this client."] = "此客户端无法使用设置面板。"
    L["Language:"] = "语言："
    L["Interface language"] = "界面语言"
    L["Game client language"] = "游戏客户端语言"
    L["Korean and Chinese may show as squares on a game client in another language."] =
        "在其他语言的游戏客户端上，韩文和中文可能显示为方块。"
    L["Pick English to get a readable interface back."] = "选择 English 即可恢复可读的界面。"
    L["The language changes after reloading the interface."] = "重新加载界面后语言才会更改。"
    L["Reload now"] = "立即重新加载"
    L["Later"] = "稍后"
    L["Yes"] = "是"
    L["No"] = "否"
    L["Cancel"] = "取消"

    -- UI/ItemHooks.lua
    L["OneKeyFishing: fishing gear (Alt+Click to remove)"] = "OneKeyFishing：钓鱼装备（Alt+点击移除）"
    L["OneKeyFishing: fishing gear"] = "OneKeyFishing：钓鱼装备"
    L["OneKeyFishing: Alt+Click to add to fishing gear"] = "OneKeyFishing：Alt+点击添加到钓鱼装备"

    -- UI/Minimap.lua
    L["Pin: next Fishing rank"] = "标记：下一级钓鱼"
    L["Leave fishing mode"] = "退出钓鱼模式"
    L["Enter fishing mode"] = "进入钓鱼模式"
    L["Settings"] = "设置"
    L["Fishing mode: %s"] = "钓鱼模式：%s"
    L["Fishing skill: %d/%d %s"] = "钓鱼技能：%d/%d %s"
    L["Session: %d catches, %s"] = "本次：%d次渔获，%s"
    L["Session: 1 catch, %s"] = "本次：1次渔获，%s"
    L["Fishing key:"] = "钓鱼键："
    L["Toggle mode key:"] = "切换模式键："
    L["How to use: press the toggle key, then the fishing key to cast,"] = "用法：按下切换键，再按钓鱼键抛竿，"
    L["and the same key again when the bobber splashes."] = "鱼漂溅起水花时再按一次同一个键。"
    L["Alt+Click items in your bags to add fishing gear."] = "在背包中 Alt+点击 物品即可添加钓鱼装备。"
    L["Left-click: toggle fishing mode"] = "左键点击：切换钓鱼模式"
    L["Shift+Left-click: statistics"] = "Shift+左键点击：统计"
    L["Right-click: menu"] = "右键点击：菜单"
    L["Drag: move this button"] = "拖动：移动此按钮"

    -- Share.lua
    L["OneKeyFishing now shares your catches under a random ID with your guild, group and friends who use it."] =
        "OneKeyFishing 现在会以随机ID与使用本插件的公会成员、队友和好友分享你的渔获。"
    L["No character names are sent, but the players you exchange with can tell which ID is yours."] =
        "不会发送角色名称，但与你交换数据的玩家可以知道哪个ID是你的。"
    L["Turn it off in Options -> AddOns -> OneKeyFishing -> Shared database."] =
        "可在 选项 -> 插件 -> OneKeyFishing -> 共享数据库 中关闭。"
    L["Got it"] = "知道了"
    L["Shared database"] = "共享数据库"
    L["Shared catch database is off"] = "共享渔获数据库已关闭"
    L["Waiting for you to read the notice"] = "等待你阅读说明"
    L["Exchange unavailable: the game refuses addon messages"] = "无法交换：游戏拒绝插件消息"
    L["Exchange paused: in combat"] = "交换已暂停：战斗中"
    L["Exchange paused: in an instance"] = "交换已暂停：在副本中"
    L["Exchange paused: loading screen"] = "交换已暂停：载入画面"
    L["Exchange paused: the game restricts addon messages here"] = "交换已暂停：游戏在此限制插件消息"
    L["Exchange paused: the game asked to slow down"] = "交换已暂停：游戏要求放慢速度"
    L["Nobody to exchange with right now"] = "当前没有可交换的对象"
    L["Exchange: %d players, %s ago"] = "交换：%d名玩家，%s前"
    L["Exchange: 1 player, %s ago"] = "交换：1名玩家，%s前"
    L["Exchange: waiting for the first exchange"] = "交换：等待第一次交换"
    L["Bundled data: version %d, %d places"] = "内置数据：版本%d，%d个地点"
    L["Records held: %d, %d places"] = "保存的记录：%d条，%d个地点"
    L["Players heard in the last hour: guild %d, group %d, friends %d, Battle.net %d"] =
        "过去一小时听到的玩家：公会%d，队伍%d，好友%d，Battle.net %d"
    L["Players exchanged with in the last hour: %d"] = "过去一小时交换过的玩家：%d"
    L["Last exchange: %s ago"] = "上次交换：%s前"
    L["Last exchange: none yet"] = "上次交换：暂无"
    L["Traffic in the last hour: %d KB"] = "过去一小时流量：%d KB"

    -- UI/Settings.lua: the Shared database page
    L["Use the shared catch database"] = "使用共享渔获数据库"
    L["Your catches (items, counts, map cells, the average spot you fish from) are shared under a random ID."] =
        "你的渔获（物品、数量、地图格子、你钓鱼的平均位置）会以随机ID分享。"
    L["They go to addon users in your guild, group and friends list. No names or gear."] =
        "数据会发送给你的公会、队伍和好友列表中的插件用户。不含名称或装备。"
    L["The players you exchange with can tell which ID is yours."] = "与你交换数据的玩家可以知道哪个ID是你的。"
    L["Turned off: nothing is sent or received, and other players' data is not counted."] =
        "关闭时：不发送也不接收任何数据，其他玩家的数据也不计入。"

    -- UI/CatchHere.lua: other players' catches
    L["%d catches from %d players"] = "%d次渔获，来自%d名玩家"

    -- UI/CatchHere.lua: items the game client does not know yet (part 3)
    L["Unknown item"] = "未知物品"
    L["The game has not shown this item yet."] = "游戏尚未显示此物品。"
    L["Reported by %d players on this map"] = "此地图上有%d名玩家报告"
    L["In the bundled data"] = "在内置数据中"
    L["Item ID: %d"] = "物品ID：%d"

    -- Channel.lua: the hidden public channel (part 3)
    L["OneKeyFishing left its hidden channel to free a chat channel slot. Try joining again."] =
        "OneKeyFishing已离开其隐藏频道，以空出一个聊天频道位置。请再试一次。"

    -- UI/Settings.lua: the public channel (part 3)
    L["Use the public channel"] = "使用公开频道"
    L["With the public channel on, they also go to every other addon user, through a hidden chat channel."] =
        "开启公开频道后，数据也会通过隐藏的聊天频道发送给其他所有插件用户。"
    L["Anyone who joins that channel by its name can see which characters in it use the addon."] =
        "任何通过名称加入该频道的人，都能看到频道中哪些角色使用本插件。"

    -- Share.lua: the public channel (part 3)
    L["OneKeyFishing now shares your catches under a random ID with other players who use it."] =
        "OneKeyFishing 现在会以随机ID与其他使用本插件的玩家分享你的渔获。"
    L["It reaches your guild, group and friends, and anyone else through a hidden chat channel."] =
        "数据会发送给你的公会、队伍和好友，也会通过隐藏的聊天频道发送给其他任何人。"
    L["Public channel: in use"] = "公开频道：使用中"
    L["Public channel: in use (fallback channel %d)"] = "公开频道：使用中（备用频道%d）"
    L["Public channel: off"] = "公开频道：关闭"
    L["Public channel: no free chat channel slot"] = "公开频道：没有空的聊天频道位置"
    L["Public channel: locked or refused by the game"] = "公开频道：已锁定或被游戏拒绝"
    L["Public channel: you left it, back at the next login"] = "公开频道：你已离开，下次登录时会重新加入"
    L["Public channel: waiting"] = "公开频道：等待中"
    L["Players heard in the last hour: guild %d, group %d, friends %d, Battle.net %d, channel %d"] =
        "过去一小时听到的玩家：公会%d，队伍%d，好友%d，Battle.net %d，频道%d"

    -- Catalog.lua: the catch catalog (part 4)
    L["Unknown zone (%d)"] = "未知区域 (%d)"

    -- Catalog.lua: spots
    L["%s (%s)"] = "%s（%s）"
    L["No exact spot"] = "无确切地点"

    -- UI/CatalogTab.lua, UI/StatsFrame.lua, UI/CatchHere.lua: the catch catalog (part 4)
    L["Catch catalog"] = "渔获目录"
    L["Search by item name"] = "按物品名称搜索"
    L["Zones: %d"] = "区域：%d"
    L["Back"] = "返回"
    L["Place"] = "地点"
    L["Skill"] = "技能"
    L["Counting the catch..."] = "正在统计渔获..."
    L["Nothing has been caught yet."] = "尚未钓到任何东西。"
    L["The catalog fills with your catches, the bundled data and, with sharing on, other players' catches."] =
        "目录会收录你的渔获、内置数据，以及开启分享时其他玩家的渔获。"
    L["You have not caught anything yet."] = "你尚未钓到任何东西。"
    L["No item matches the search."] = "没有符合搜索的物品。"
    L["No data for this item under these filters."] = "在这些筛选条件下没有此物品的数据。"
    L["Click an item to see where else it is caught."] = "点击物品以查看还能在哪里钓到。"

    -- UI/CatalogTab.lua: the map pin (part 4)
    L["Set a map pin here"] = "在此设置地图标记"

    -- Catalog.lua, UI/ItemHooks.lua, UI/Minimap.lua, UI/Settings.lua: catch chances in tooltips (part 4)
    L["%s (%d players)"] = "%s（%d 名玩家）"
    L["Caught in:"] = "钓获地点："
    L["Likely catch here:"] = "此处可能钓到："
    L["Show catch chances in tooltips"] = "在鼠标提示中显示钓获几率"

    -- UI/CatchHere.lua, UI/CatalogTab.lua: the Water filter (part 4)
    L["Water: %s"] = "水域：%s"
    L["Everywhere"] = "所有地方"
    L["Open water"] = "开阔水域"
    L["Pools"] = "鱼群"
    -- Fishing/Sound.lua, UI/Settings.lua, UI/Minimap.lua: the fishing sounds (spec 013)
    L["Sound effects"] = "音效"
    L["Play fishing sounds"] = "播放钓鱼音效"
    L["A bell rings when you cast, and a sound plays when you hook."] = "抛竿时响起铃声，收竿时播放音效。"
    L["A notification follows when the loot holds an Uncommon or better item."] = "战利品中有优秀或更高品质的物品时，随后播放提示音。"
    L["Only while fishing mode is on; silent in a fight."] = "仅在钓鱼模式中播放；战斗中静音。"
    L["Turn fishing sounds on"] = "开启钓鱼音效"
    L["Turn fishing sounds off"] = "关闭钓鱼音效"
    -- UI/Settings.lua: the volume of the fishing sounds (spec 013)
    L["Volume"] = "音量"
    L["%d%%"] = "%d%%"
    -- UI/Settings.lua: game sound in the background while fishing (spec 013)
    L["Fishing sound in the background"] = "后台钓鱼声音"
    L["All game sound keeps playing while the game window is in the background."] = "游戏窗口在后台时，所有游戏声音继续播放。"
    L["Only while fishing mode is on; your own game setting comes back when the mode ends."] =
        "仅在钓鱼模式中生效；模式结束后恢复你原来的游戏设置。"
    -- UI/Settings.lua: the splash focus (spec 013)
    L["Splash focus while fishing"] = "钓鱼时突出水花声"
    L["Music, ambience and dialog are silenced and sound effects raised, so the bobber's splash stands out."] =
        "音乐、环境音和对话静音，音效调高，让浮标的水花声更清楚。"
    L["Lifted in a fight; everything comes back when fishing mode ends."] = "战斗中解除；钓鱼模式结束后全部恢复。"
    -- Item kinds (spec 014)
    L["Fish"] = "鱼类"
    L["Containers"] = "容器"
    L["Potions & drinks"] = "药水和饮料"
    L["Reagents & herbs"] = "材料和草药"
    L["Other"] = "其他"
    L["Trophies"] = "奖杯鱼"
    L["Quest"] = "任务物品"
    L["%s (%d/%d)"] = "%s (%d/%d)"
    L["New trophy: %s (%d/%d)"] = "新奖杯鱼：%s (%d/%d)"
    L["Best places"] = "最佳地点"
    L["Catalog"] = "目录"
    L["Level"] = "等级"
    L["No subzone"] = "无子区域"
    L["Safe for me: %s"] = "对我安全：%s"
    L["A town of the Alliance"] = "联盟的城镇"
    L["A town of the Horde"] = "部落的城镇"
    L["Every spot here is in a town of the other faction."] = "这里的所有钓点都在另一阵营的城镇中。"
    L["On"] = "开"
    L["Off"] = "关"
    L["Continent: %s"] = "大陆：%s"
    L["Nothing matches the filters."] = "没有符合筛选条件的结果。"
    L["%d%% of the catch here has no price: the gold may be higher."] = "此处%d%%的渔获没有价格：实际金币可能更高。"
    L["%s: %s chance, %s each, %d%% of the gold"] = "%s：几率%s，每个%s，占金币%d%%"
    L["Kinds: All"] = "类别：全部"
    L["Kinds: %d of %d"] = "类别：%d/%d"
    L["The kind filter hides every item."] = "类别筛选隐藏了所有物品。"
    L["The kind filter hides the matches."] = "类别筛选隐藏了匹配项。"
    L["Sort: %s"] = "排序：%s"
    L["Name"] = "名称"
    L["No price"] = "无价格"

    -- Auctionator as a price source (specs/019-auctionator-prices): Auction.lua, Settings.lua, StatsFrame.lua
    L["Prices come from Auctionator."] = "价格来自 Auctionator。"
    L["Auction prices"] = "拍卖价格"
    L["Take prices from Auctionator"] = "使用 Auctionator 的价格"
    L["Show the Fish tab on the auction house"] = "在拍卖行显示“鱼类”标签页"
    L["The scan stays in the statistics window, the minimap menu and /okf scan."] = "扫描仍可在统计窗口、小地图菜单和 /okf scan 中进行。"
    L["Auctionator is not installed."] = "未安装 Auctionator。"
    L["This version of Auctionator is not supported."] = "不支持此版本的 Auctionator。"
    L["Auctionator failed this session: the addon's own scan is in use."] = "Auctionator 在本次会话中出错：改用插件自己的扫描。"
    L["Prices come from the addon's own scan (last scan %s)."] = "价格来自插件自己的扫描（上次扫描：%s）。"
    L["Prices come from the addon's own scan (no scan yet)."] = "价格来自插件自己的扫描（尚未扫描）。"
    L["Auction prices are off: catch values use vendor prices."] = "拍卖价格已关闭：渔获价值使用商人价格。"
    L["Your catches: %d priced by Auctionator, %d by the addon's scan, %d at vendor price, %d without a price."] =
        "你的渔获：%d 项采用 Auctionator 价格，%d 项采用插件扫描价格，%d 项仅有商人价格，%d 项无价格。"
    L["Values: higher of vendor and Auctionator price."] = "价值：取商人价格与 Auctionator 价格中较高者。"
    L["%d of your catches have no Auctionator price: run its scan."] = "你的渔获中有 %d 项没有 Auctionator 价格：请运行它的扫描。"

    -- Camp bonus tag and filter values (specs/020-camp-buffs): Catalog.lua
    L["Fishing Rack bonus"] = "钓鱼架加成"
    L["Fishing Hut bonus"] = "钓鱼小屋加成"
    L["Bonus catch: comes only with the buff of a Fishing Rack (Uncommon Fishing)."] = "加成渔获：只有在钓鱼架的增益效果（优秀钓鱼）下才会钓到。"
    L["Bonus catch: comes only with the buff of a Fishing Hut (Rare Fishing)."] = "加成渔获：只有在钓鱼小屋的增益效果（稀有钓鱼）下才会钓到。"
    L["Bonus catch: comes only with the buff of a Fishing Rack or a Fishing Hut."] = "加成渔获：只有在钓鱼架或钓鱼小屋的增益效果下才会钓到。"
    L["%s with the bonus"] = "加成时 %s"
    L["All catches"] = "全部渔获"
    L["No camp bonus"] = "无营地加成"
    L["Fishing Rack"] = "钓鱼架"
    L["Fishing Hut"] = "钓鱼小屋"

    -- The Camp bonus filter button (specs/020-camp-buffs): CatchHere.lua, CatalogTab.lua
    L["Camp bonus"] = "营地加成"
    L["Show the catches made with a camp bonus: the fishing buff of a Fishing Rack or a Fishing Hut by a campfire."] =
        "显示在营地加成下的渔获：在营火旁放置的钓鱼架或钓鱼小屋所给予的钓鱼增益效果。"
    L["\"No camp bonus\" also holds older catches for which the bonus is not known."] = "“无营地加成”也包含不知道是否有加成的较早渔获。"

    -- The camp bonus notices and their setting (specs/020-camp-buffs): Camp.lua, Settings.lua
    L["The Fishing Rack bonus ends in 5 minutes."] = "钓鱼架加成将在5分钟后结束。"
    L["The Fishing Rack bonus has ended."] = "钓鱼架加成已结束。"
    L["The Fishing Hut bonus ends in 5 minutes."] = "钓鱼小屋加成将在5分钟后结束。"
    L["The Fishing Hut bonus has ended."] = "钓鱼小屋加成已结束。"
    L["Warn when a camp bonus is ending"] = "营地加成即将结束时提醒"

    -- The camp bonus rows of the statistics (specs/020-camp-buffs): StatsFrame.lua
    L["Casts with a camp bonus"] = "营地加成下的抛竿"
    L["Bonus catches"] = "加成渔获"

    -- The Camp bonus button and Bonus catches only (spec 020 follow-up): Catalog.lua, CatchHere.lua
    L["Bonus catches only"] = "仅加成渔获"
    L["Camp bonus: All"] = "营地加成：全部"
    L["Camp bonus: No bonus"] = "营地加成：无"
    L["Camp bonus: Bonus only"] = "营地加成：仅加成"
    L["Camp bonus: Rack"] = "营地加成：钓鱼架"
    L["Camp bonus: Hut"] = "营地加成：小屋"
    L["No bonus catch has been recorded here yet."] = "这里尚未记录加成渔获。"
    L["No bonus catch has been recorded yet."] = "尚未记录加成渔获。"

    -- Import and export (specs/027-import-export): UI/TransferPage.lua
    L["Import and export"] = "导入和导出"
    L["Import"] = "导入"
    L["Import a string"] = "导入字符串"
    L["Export my data"] = "导出我的数据"
    L["Move catch data between players without both being online: export it, send the text, import it."] =
        "无需双方同时在线即可交换钓鱼数据：导出、发送文本、再导入。"
    L["Imported data counts even with the shared database off."] = "即使关闭共享数据库，导入的数据也会计入。"
    L["Data you imported still counts."] = "导入的数据仍然计入。"
    L["Preparing..."] = "正在准备..."
    L["Nothing to export yet: catch some fish first."] = "还没有可导出的数据：先钓几条鱼吧。"
    L["Your own data is still being prepared: choose Export my data again in a minute."] =
        "你自己的数据仍在准备中：请一分钟后再次选择导出我的数据。"
    L["%d records, %d KB. Press Ctrl+C to copy, then paste it where the other player can read it."] =
        "%d 条记录，%d KB。按 Ctrl+C 复制，然后粘贴到其他玩家能看到的地方。"
    L["It holds anonymous IDs and catch counts per place, no names."] = "只包含匿名 ID 和各地点的渔获数，不含名字。"
    L["Importing: %d of %d records checked..."] = "正在导入：已检查 %d / %d 条记录..."
    L["Paste a string with Ctrl+V, then press Import."] = "用 Ctrl+V 粘贴文本，然后点击导入。"
    L["Pasted %d KB. Press Import."] = "已粘贴 %d KB。请点击导入。"
    L["No catch data found in the text."] = "文本中没有找到钓鱼数据。"
    L["The text is incomplete: copy the whole string again."] = "文本不完整：请重新复制整段文本。"
    L["This string comes from a newer version of the addon: update OneKeyFishing."] = "此文本来自更新版本的插件：请更新 OneKeyFishing。"
    L["The text is damaged: copy the whole string again."] = "文本已损坏：请重新复制整段文本。"
    L["Imported: %d new, %d already known, %d your own, %d refused."] = "已导入：新 %d 条，已有 %d 条，自己的 %d 条，拒绝 %d 条。"

    -- The Luremaster switch and its tooltip line (spec 028): Catalog.lua
    L["Luremaster: Off"] = "诱饵大师：关"
    L["Luremaster: Rank 1"] = "诱饵大师：等级1"
    L["Luremaster: Rank 2"] = "诱饵大师：等级2"
    L["Without Luremaster: %s, with rank %d: %s"] = "无诱饵大师：%s，等级%d：%s"

    -- The Luremaster button's menu and tooltip (spec 028): CatchHere.lua
    L["Rank %d"] = "等级%d"
    L["Rank %d (yours)"] = "等级%d（你的）"
    L["Adds the extra fish of the Luremaster talent at the chosen rank to the chances, pieces and gold per hour."] =
        "把所选等级的诱饵大师天赋带来的额外鱼计入几率、数量和每小时金币。"

    -- The Luremaster rows of the statistics (spec 028): StatsFrame.lua
    L["Luremaster extra fish"] = "诱饵大师额外的鱼"
    L["Luremaster value"] = "诱饵大师价值"
    L["Extra pieces the Luremaster talent brought."] = "诱饵大师天赋多带来的数量。"
    L["Value of the extra pieces of the Luremaster talent."] = "诱饵大师天赋额外数量的价值。"

    -- The Luremaster notice and its setting (spec 028): Fishing/Luremaster.lua, Settings.lua
    L["Luremaster works only with a lure on the pole, and there is none in your bags."] = "诱饵大师只在鱼竿上有鱼饵时生效，而你的背包里没有鱼饵。"
    L["Warn when Luremaster has no lure"] = "诱饵大师没有鱼饵时提醒"

    -- The notifications page, the toasts' place and the warning sound (spec 034): Settings.lua, Toast.lua
    L["Notifications"] = "通知"
    L["Warnings"] = "警告"
    L["Show a notice when nothing is caught"] = "什么也没钓到时显示提示"
    L["Show a notice for a new trophy"] = "钓到新奖杯鱼时显示提示"
    L["Fishing sounds: %s. Warning sound: %s."] = "钓鱼音效：%s。警告音：%s。"
    L["Position"] = "位置"
    L["Move notifications"] = "移动通知"
    L["Drag to place the notifications."] = "拖动以放置通知。"
    L["A notice"] = "普通提示"
    L["Good news"] = "好消息"
    L["A warning"] = "警告提示"
    L["Done"] = "完成"
    L["Reset"] = "重置"
    L["Notifications cannot be moved in combat."] = "战斗中无法移动通知。"
    L["Play a sound with warnings"] = "警告时播放音效"
    L["Red warnings (skill cap, camp bonus, Luremaster) play the game's warning sound. Silent in a fight."] =
        "关于技能上限、营地加成或诱饵大师的红色提示会播放游戏的警告音。战斗中静音。"
    L["now"] = "现在"
    L["in %d d"] = "%d天后"
    L["in %d d %d h"] = "%d天%d小时后"
    L["in %d h"] = "%d小时后"
    L["in %d h %d min"] = "%d小时%d分钟后"
    L["in %d min"] = "%d分钟后"
    L["Extravaganza"] = "钓鱼大赛"
    L["Stranglethorn Fishing Extravaganza %s"] = "荆棘谷钓鱼大赛：%s"
    L["The Extravaganza has begun"] = "钓鱼大赛开始了"
    L["The first winner is announced"] = "第一位获胜者已公布"
    L["The schools are gone; Riggle Bassbait takes fish until %s"] = "鱼群已消失；里格·巴斯拜特收鱼至%s"
    L["Master Angler"] = "钓鱼大师"
    L["Tastyfish %d/%d"] = "可口鱼 %d/%d"
    L["Bring them to Riggle"] = "交给里格"
    L["~%s to 40"] = "距40条~%s"
    L["%s left"] = "剩余%s"
    L["Riggle Bassbait"] = "里格·巴斯拜特"
    L["40 Speckled Tastyfish: bring them to Riggle Bassbait"] = "40条斑点可口鱼：交给里格·巴斯拜特"
    L["Master Angler until %s"] = "钓鱼大师，至%s"
    L["The realm's time is not known yet"] = "服务器时间尚不可知"
    L["Next contest: %s (%s)"] = "下次大赛：%s（%s）"
    L["Extravaganza: %s"] = "钓鱼大赛：%s"
    L["The contest is on: %s left"] = "大赛进行中：剩余%s"
    L["Extravaganza: on, %s left"] = "钓鱼大赛：进行中，剩余%s"
    L["Extravaganza: turn in until %s"] = "钓鱼大赛：上交截止%s"
    L["Fishing %d or more keeps the fish from escaping."] = "钓鱼技能%d或以上可防止鱼逃脱。"
    L["Restart the game to finish the update."] = "请重新启动游戏以完成更新。"
    L["Fishing skill %d"] = "钓鱼技能%d"
    L["No Fishing skill"] = "没有钓鱼技能"
    L["A fishing pole"] = "鱼竿"
    L["Buy a fishing pole from a fishing supplier"] = "向渔具商人购买鱼竿"
    L["Lures: %d"] = "鱼饵：%d"
    L["Bring lures: they raise the catch"] = "带上鱼饵：可提高渔获"
    L["Free bag slots: %d"] = "背包空位：%d"
    L["Free at least %d bag slots"] = "至少腾出%d个背包空位"
    L["Stranglethorn Fishing Extravaganza"] = "荆棘谷钓鱼大赛"
    L["Contest"] = "大赛"
    L["Guide"] = "指南"
    L["Preparation"] = "准备"
    L["Where to fish"] = "钓鱼地点"
    L["Tastyfish"] = "可口鱼"
    L["No contest data yet"] = "尚无大赛数据"
    L["Speckled Tastyfish on the contest map: %d"] = "大赛地图上的斑点可口鱼：%d"
    L["Rare fish in the bags: %s"] = "背包中的稀有鱼：%s"
    L["Winners heard on your layer: %d"] = "在你的位面听到的获胜者：%d"
    L["Jang"] = "张"
    L["Fishbot 5000"] = "钓鱼机器人5000"
    L["takes the 40 Speckled Tastyfish"] = "收取40条斑点可口鱼"
    L["trades the coins for prizes"] = "用硬币兑换奖品"
    L["takes the rare fish"] = "收取稀有鱼"
    L["Rules"] = "规则"
    L["Catch 40 Speckled Tastyfish and bring them to Riggle Bassbait in Booty Bay."] = "钓到40条斑点可口鱼，交给藏宝海湾的里格·巴斯拜特。"
    L["The first 250 players of each game mode win."] = "每种游戏模式的前250名玩家获胜。"
    L["The schools show along the coast of Stranglethorn Vale on Sundays, 14:00 to 16:00 realm time."] =
        "每周日服务器时间14:00至16:00，鱼群出现在荆棘谷海岸。"
    L["Riggle takes fish one hour longer. The Tastyfish expire after 4 hours."] = "里格多收一小时鱼。可口鱼4小时后过期。"
    L["Bring lures, set your Hearthstone in Booty Bay and free a few bag slots."] = "带上鱼饵，将炉石绑定在藏宝海湾，并腾出几个背包空位。"
    L["The coast has monsters, and on a PvP game mode other players."] = "海岸有怪物，在PvP游戏模式中还有其他玩家。"
    L["A farther camera shows more of the water: click %s or type %s."] = "更远的镜头能看到更多水面：点击%s或输入%s。"
    L["Water walking takes you to the schools on the water: %s."] = "水上行走能带你走到水面上的鱼群旁：%s。"
    L["Farther camera"] = "更远的镜头"
    L["Default camera"] = "默认镜头"
    L["Rare fish"] = "稀有鱼"
    L["A rare contest fish can bite at the schools; Fishbot 5000 trades it for a reward."] =
        "鱼群中可能钓到稀有的大赛鱼；钓鱼机器人5000会用奖励交换。"
    L["Rewards"] = "奖励"
    L["The winner gets the Arcanite Fishing Pole, an Extravagant Extravaganza Coin and a title."] =
        "获胜者获得奥金鱼竿、一枚奢华大赛硬币和一个头衔。"
    L["Jang trades the coins for prizes and coin bags."] = "张用硬币兑换奖品和硬币袋。"
    L["Rare fish and their rewards"] = "稀有鱼及其奖励"
    L["The winner's rewards, Jang's prizes and coin bags"] = "获胜者奖励、张的奖品和硬币袋"
    L["Where the NPCs stand"] = "NPC位置"
    L["Rare fish: %s! Fishbot 5000 gives %s for it. Expires in 4 h"] = "稀有鱼：%s！钓鱼机器人5000会用%s交换。4小时后过期"
    L["Rare fish: %s! Expires in 4 h"] = "稀有鱼：%s！4小时后过期"
    L["You are this week's Master Angler!"] = "你是本周的钓鱼大师！"
    L["Extravaganza helper"] = "钓鱼大赛助手"
    L["Notices, the Tastyfish counter, the pin on Riggle and the catch areas of the Sunday contest."] =
        "周日大赛的通知、可口鱼计数、里格标记和捕获区域。"
    L["The window and /okf event work with the helper off too."] = "关闭助手后，窗口和/okf event仍可使用。"
    L["Notices before the start"] = "开始前的通知"
    L["A day, an hour, 30 minutes and 5 minutes before the start."] = "开始前一天、一小时、30分钟和5分钟。"
    L["Notices during the contest"] = "大赛期间的通知"
    L["The start, the first winner and the end."] = "开始、第一位获胜者和结束。"
    L["Show the Tastyfish counter under the indicator"] = "在指示器下方显示可口鱼计数"
    L["During the contest in Stranglethorn Vale."] = "在荆棘谷的大赛期间。"
    L["Show the Tastyfish counter in the compact statistics"] = "在精简统计中显示可口鱼计数"
    L["During the contest in Stranglethorn Vale, and the title's end while it lasts."] = "在荆棘谷的大赛期间，以及头衔有效时的结束时间。"
    L["Pin Riggle at 40"] = "满40条时标记里格"
    L["Once per contest, when the bags first hold 40 Speckled Tastyfish."] = "每场大赛一次，背包中首次有40条斑点可口鱼时。"
    L["Show catch areas on the maps"] = "在地图上显示捕获区域"
    L["Where players of the addon caught Speckled Tastyfish, on the world map and the minimap:"] =
        "插件玩家钓到斑点可口鱼的地方，显示在世界地图和小地图上："
    L["Green: the most"] = "绿色：最多"
    L["Yellow: many"] = "黄色：很多"
    L["Orange: some"] = "橙色：一些"
    L["Red: few"] = "红色：很少"
    L["Paler: from one player only"] = "较淡：仅来自一名玩家"
    L["On contest day"] = "大赛当天"
    L["Always"] = "总是"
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
    L["Fishing pools"] = "鱼群"
    L["Fishing pool notices"] = "鱼群通知"
    L["Hover a fishing pool with the mouse before you cast: its catches are then counted apart."] =
        "抛竿前将鼠标移到鱼群上：其渔获将单独计算。"
    L["Fishing pool nearby: %s"] = "附近的鱼群：%s"
    L["This zone has fishing pools."] = "这个区域有鱼群。"
    L["This subzone has fishing pools."] = "这个子区域有鱼群。"
    L["This spot has fishing pools."] = "这个地点有鱼群。"
    L["Show fishing pools on the maps"] = "在地图上显示鱼群"
    L["Fishing pools: %d spots"] = "鱼群：%d 个地点"
    L["Nearest fishing pool"] = "最近的鱼群"
    L["Confirmed by players"] = "已由玩家确认"
    L["Possible spot"] = "可能的地点"
end)
