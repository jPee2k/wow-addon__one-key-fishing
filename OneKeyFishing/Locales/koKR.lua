-- Korean translation. Keys are the English texts of Locales/enUS.lua.
local _, ns = ...

ns.AddTranslation("koKR", "한국어", function(L)
    -- Core.lua
    L["Fishing action (cast / hook)"] = "낚시 동작 (던지기 / 낚아채기)"
    L["Toggle fishing mode"] = "낚시 모드 전환"
    L["Your saved data comes from a newer version of OneKeyFishing. Update the addon to avoid problems."] =
        "저장된 데이터가 더 새로운 버전의 OneKeyFishing에서 만들어졌습니다. 문제를 피하려면 애드온을 업데이트하세요."
    L["Your game client has no translation, so the addon is in English. Others, such as %s, are in /okf config."] =
        "게임 클라이언트에 맞는 번역이 없어 애드온이 영어로 표시됩니다. " ..
        "%s 등 다른 언어는 /okf config에서 고를 수 있습니다."

    -- Gear.lua
    L["Fishing pole set."] = "낚싯대를 지정했습니다."
    L["This item cannot be used as fishing gear."] = "이 아이템은 낚시 장비로 사용할 수 없습니다."
    L["Already in the list."] = "이미 목록에 있습니다."
    L["Added."] = "추가했습니다."
    L["Fishing pole: automatic (best in bags)."] = "낚싯대: 자동 (가방에서 가장 좋은 것)."
    L["Removed from fishing gear."] = "낚시 장비에서 제거했습니다."
    L["No fishing pole found in your bags."] = "가방에 낚싯대가 없습니다."
    L["Not in your bags: %s"] = "가방에 없음: %s"
    L["Not in your bags."] = "가방에 없는 아이템입니다."
    L["No free bag space to take off %s."] = "가방에 빈 칸이 없어 벗을 수 없습니다: %s."
    L["Fishing mode needs a free bag slot for %s."] = "낚시 모드를 켜려면 가방에 빈 칸이 필요합니다: %s."
    L["an item"] = "아이템"

    -- Bags.lua
    L["Cannot apply %s, skipping it until fishing mode is turned on again."] =
        "%s을(를) 사용할 수 없습니다. 낚시 모드를 다시 켤 때까지 건너뜁니다."
    L["Not enough bag space to loot %s. It will be opened again when you free a bag slot."] =
        "가방 공간이 부족해 %s의 내용물을 획득할 수 없습니다. 가방 칸을 비우면 다시 엽니다."
    L["Cannot open %s, skipping it for this session."] = "%s을(를) 열 수 없습니다. 이번 세션 동안 건너뜁니다."

    -- Action.lua
    L["You have not learned Fishing."] = "낚시를 배우지 않았습니다."
    L["No key is bound to 'Fishing action'. Bind one in Options -> Keybindings -> OneKeyFishing."] =
        "'낚시 동작'에 지정된 키가 없습니다. 설정 -> 단축키 -> OneKeyFishing에서 지정하세요."

    -- Mode.lua
    L["Cannot enter fishing mode in combat."] = "전투 중에는 낚시 모드를 켤 수 없습니다."
    L["Cannot enter fishing mode while dead."] = "죽은 상태에서는 낚시 모드를 켤 수 없습니다."
    L["Fishing mode %s."] = "낚시 모드 %s."
    L["ON"] = "켜짐"
    L["OFF"] = "꺼짐"
    L["Restored game settings from an unfinished fishing session."] = "끝나지 않은 낚시 세션의 게임 설정을 복원했습니다."
    L["Fishing mode is off. Press your 'Toggle fishing mode' key first."] =
        "낚시 모드가 꺼져 있습니다. 먼저 '낚시 모드 전환' 키를 누르세요."
    L["The fishing key is paused in combat."] = "전투 중에는 낚시 키가 일시 중지됩니다."
    L["Leaving fishing mode after combat."] = "전투가 끝나면 낚시 모드를 종료합니다."
    L["Press %s to take your weapons back."] = "%s 키를 눌러 무기를 다시 장착하세요."

    -- Auction.lua
    L["Scanning %d/%d"] = "검색 중 %d/%d"
    L["Scan fish prices"] = "물고기 가격 검색"
    L["Auction scan finished: %d of %d price(s) found."] = "경매장 검색 완료: %d/%d개 가격 확인."
    L["Open the auction house first."] = "먼저 경매장을 여세요."
    L["Nothing to scan yet: catch some fish first."] = "아직 검색할 것이 없습니다. 먼저 물고기를 낚으세요."
    L["Scanning auction prices of %d item(s)..."] = "아이템 %d개의 경매장 가격 검색 중..."
    L["Auction scan stopped: %d of %d price(s) found."] = "경매장 검색 중지: %d/%d개 가격 확인."
    L["Auction scan stopped: the auction house does not answer (%d of %d price(s) found). Log out and back in."] =
        "경매장 검색 중지: 경매장이 응답하지 않습니다 (%d/%d개 가격 확인). 로그아웃 후 다시 접속하세요."
    L["The auction house does not answer. Log out and back in to bring it back."] =
        "경매장이 응답하지 않습니다. 로그아웃 후 다시 접속하면 복구됩니다."
    L["Auction house not answering"] = "경매장 응답 없음"

    -- Skill.lua
    L["Apprentice"] = "수습"
    L["Journeyman"] = "숙련"
    L["Expert"] = "전문"
    L["Artisan"] = "장인"
    L["Any fishing trainer teaches it (capitals and towns; the minimap can track trainers)."] =
        "모든 낚시 전문기술 상급자에게 배울 수 있습니다 (수도와 마을, 미니맵에서 상급자 추적 가능)."
    L["Buy the book \"%s\" from %s in %s, %s."] = "'%s' 책을 %s에게서 구입하세요 (%s, %s)."
    L["Do the quest \"%s\" from %s at %s, %s."] = "퀘스트 '%s'를 완료하세요. 퀘스트 제공: %s (%s, %s)."
    L["%s Fishing needs character level %d."] = "%s 낚시는 캐릭터 레벨 %d이(가) 필요합니다."
    L["Map pin"] = "지도 핀"
    L["Fishing skill capped (%d/%d): learn %s Fishing to go on."] = "낚시 숙련도가 최대입니다 (%d/%d). 계속하려면 %s 낚시를 배우세요."
    L["You can learn %s Fishing now."] = "이제 %s 낚시를 배울 수 있습니다."
    L["Next rank: %s Fishing, from skill %d."] = "다음 등급: %s 낚시, 숙련도 %d부터."
    L["Next rank: %s Fishing, from skill %d and character level %d."] = "다음 등급: %s 낚시, 숙련도 %d 및 캐릭터 레벨 %d부터."
    L["Next rank: %s Fishing, from character level %d."] = "다음 등급: %s 낚시, 캐릭터 레벨 %d부터."
    L["Next rank: %s Fishing, ready to learn."] = "다음 등급: %s 낚시, 지금 배울 수 있습니다."

    -- UI/CopyWindow.lua
    L["Click the text, then Ctrl+A and Ctrl+C to copy."] = "텍스트를 클릭한 후 Ctrl+A, Ctrl+C로 복사하세요."

    -- UI/Indicator.lua
    L["Cast"] = "던지기"
    L["Hook!"] = "낚아채기!"
    L["Apply lure"] = "미끼 사용"
    L["Open"] = "열기"
    L["No bobber"] = "찌 없음"
    L["Paused in combat"] = "전투 중 일시 정지"
    L["Drag to move. Lock it in the settings."] = "끌어서 이동합니다. 설정에서 고정할 수 있습니다."

    -- UI/Toast.lua
    L["Caught: %s"] = "낚음: %s"
    L["Nothing caught"] = "아무것도 낚지 못함"

    -- Core/MapPin.lua and its toasts in UI/Toast.lua
    L["The game did not accept the map pin."] = "게임이 지도 핀을 받아들이지 않았습니다."
    L["Map pin: %s. Open the world map to see it."] = "지도 핀: %s. 세계 지도를 열어 확인하세요."
    L["Replace your map pin with this place?"] = "지도 핀을 이 장소로 바꾸시겠습니까?"
    L["Replace"] = "바꾸기"

    -- UI/StatsFrame.lua
    L["Pin"] = "핀"
    L["Time fishing"] = "낚시 시간"
    L["Time casting"] = "찌 대기 시간"
    L["Casts"] = "던진 횟수"
    L["Cut short"] = "중단됨"
    L["Catches"] = "어획"
    L["Catches per hour"] = "시간당 어획"
    L["Value"] = "가치"
    L["Gold per hour"] = "시간당 골드"
    L["OneKeyFishing - Statistics"] = "OneKeyFishing - 통계"
    L["Session"] = "세션"
    L["This zone"] = "현재 지역"
    L["All time"] = "전체"
    L["Best catches (all time)"] = "최고의 어획 (전체)"
    L["Best catches (this session)"] = "최고의 어획 (이번 세션)"
    L["Quality"] = "품질"
    L["Rarity"] = "희귀도"
    L["Nothing caught this session yet."] = "이번 세션에서 아직 잡은 것이 없습니다."
    L["Pieces caught: %d"] = "잡은 개수: %d"
    L["Value when caught: %s"] = "잡았을 때 가치: %s"
    L["Per piece: %s"] = "개당: %s"
    L["Fold to the session"] = "세션으로 접기"
    L["Unfold the window"] = "창 펼치기"
    L["%dk"] = "%d천"
    L["Zones (all time)"] = "지역 (전체)"
    L["Reset session"] = "세션 초기화"
    L["Reset the fishing statistics of this session?"] = "이번 세션의 낚시 통계를 초기화하시겠습니까?"
    L["Reset all"] = "모두 초기화"
    L["Delete ALL fishing statistics of this character?"] = "이 캐릭터의 낚시 통계를 모두 삭제하시겠습니까?"
    L["Scan auction prices"] = "경매장 가격 검색"
    L["Fishing skill: %d/%d %s%s"] = "낚시 숙련도: %d/%d %s%s"
    L["(+%d this session)"] = "(이번 세션 +%d)"
    L["Fishing is not learned."] = "낚시를 배우지 않았습니다."
    L["Values: higher of vendor and auction price (scanned %s)"] =
        "가치: 상점 판매가와 경매장 가격 중 높은 값 (검색: %s)"
    L["%dm"] = "%d분"
    L["%dh %02dm"] = "%d시간 %02d분"
    L["Values: vendor price (scan the auction house for market prices)"] =
        "가치: 상점 판매가 (시세를 보려면 경매장을 검색하세요)"
    L["%d catches, %s"] = "어획 %d회, %s"
    L["1 catch, %s"] = "어획 1회, %s"
    L["No catches yet."] = "아직 어획이 없습니다."
    L["Time"] = "시간"
    L["Results"] = "결과"
    L["Money"] = "골드"
    L["Refresh"] = "새로고침"
    L["Time in fishing mode. Paused while AFK if that option is on."] =
        "낚시 모드로 보낸 시간입니다. 해당 옵션이 켜져 있으면 자리 비움 중에는 멈춥니다."
    L["Time with the bobber in the water."] = "찌가 물에 떠 있던 시간입니다."
    L["Fishing casts made in fishing mode."] = "낚시 모드에서 던진 횟수입니다."
    L["Casts that brought loot."] = "전리품을 얻은 던지기입니다."
    L["Casts the game ended without loot: no fish hooked, or the line ran out. Not those you cut short."] =
        "게임이 전리품 없이 끝낸 던지기입니다: 물고기를 낚아채지 못했거나 낚싯줄을 끝까지 둔 경우입니다. 직접 끝낸 던지기는 중단됨에 셉니다."
    L["Casts you ended before the game did: a recast, a step, another spell."] =
        "게임보다 먼저 직접 끝낸 던지기입니다: 다시 던지기, 이동, 다른 주문."
    L["Catches per hour of fishing time. Updated with every cast and with Refresh."] =
        "낚시 시간 1시간당 어획입니다. 던질 때마다, 그리고 새로고침할 때 갱신됩니다."
    L["Items caught, at the higher of vendor and auction price; with few lots listed, the vendor price."] =
        "낚은 아이템의 가치입니다. 상점 판매가와 경매장 가격 중 높은 값으로 계산하며, 매물이 적으면 상점 판매가를 씁니다."
    L["Each catch keeps the price of the moment it was caught."] =
        "낚은 순간의 가격이 그대로 유지됩니다."
    L["Waiting for a fresh auction price (up to 7 days): %d"] =
        "새 경매장 가격을 기다리는 중 (최대 7일): %d"
    L["Value per hour of fishing time. Updated with every cast and with Refresh."] =
        "낚시 시간 1시간당 가치입니다. 던질 때마다, 그리고 새로고침할 때 갱신됩니다."

    -- UI/CatchHere.lua and the tabs of UI/StatsFrame.lua
    L["Statistics"] = "통계"
    L["What can be caught here"] = "여기서 낚이는 것"
    L["Skill: Up to %d"] = "숙련도: %d까지"
    L["Skill: All"] = "숙련도: 전체"
    L["Up to %d"] = "%d까지"
    L["Up to %d (yours)"] = "%d까지 (내 숙련도)"
    L["All (%d+)"] = "전체 (%d+)"
    L["All (%d+) (yours)"] = "전체 (%d+) (내 숙련도)"
    L["Catches with skill up to %d."] = "숙련도 %d까지의 낚시 결과."
    L["Catches with any skill."] = "모든 숙련도의 낚시 결과."
    L["Misses only with skill %s."] = "빈 낚시는 숙련도 %s만 반영합니다."
    L["Nothing caught: little data"] = "아무것도 낚지 못함: 데이터 부족"
    L["Source: %s"] = "출처: %s"
    L["All"] = "전체"
    L["Only mine"] = "내 것만"
    L["%d catches"] = "어획 %d회"
    L["1 catch"] = "어획 1회"
    L["Nothing caught: %s"] = "아무것도 낚지 못함: %s"
    L["Numbers for the whole map: few catches at this spot."] = "지도 전체 수치: 이 지점의 어획이 적습니다."
    L["Little data"] = "데이터 부족"
    L["Nothing has been caught here yet."] = "아직 여기서 낚은 것이 없습니다."
    L["and %d more"] = "외 %d개"
    L["No bundled data in this version: only your own catches are shown."] = "이 버전에는 기본 제공 데이터가 없습니다: 내 어획만 표시됩니다."
    L["No bundled data in this version."] = "이 버전에는 기본 제공 데이터가 없습니다."
    L["The game does not show this place on the map."] = "게임이 이 장소를 지도에 표시하지 않습니다."
    L["Item"] = "아이템"
    L["Chance"] = "확률"
    L["Per catch"] = "어획당"
    L["Price"] = "가격"


    -- Prices (the few-lots mark in both tabs)
    L["few lots"] = "매물 적음"
    L["Auction price (OneKeyFishing): %s (few lots)"] = "경매장 가격 (OneKeyFishing): %s (매물 적음)"
    L["Auction price (OneKeyFishing): %s"] = "경매장 가격 (OneKeyFishing): %s"

    -- Debug.lua
    L["OneKeyFishing - debug report"] = "OneKeyFishing - 디버그 보고서"

    -- UI/Settings.lua
    L["Auto loot while fishing"] = "낚시 중 자동 획득"
    L["Show the interact icon over the bobber"] = "찌 위에 상호작용 아이콘 표시"
    L["Leave fishing mode when attacked"] = "공격받으면 낚시 모드 종료"
    L["Equip fishing pole and fishing gear"] = "낚싯대와 낚시 장비 착용"
    L["Apply lures automatically"] = "미끼 자동 사용"
    L["Open clams and fished containers"] = "대합과 낚은 상자 열기"
    L["Show the action indicator and cast timer"] = "동작 표시기와 던지기 타이머 표시"
    L["Lock the indicator position"] = "표시기 위치 고정"
    L["Show catch notifications"] = "어획 알림 표시"
    L["Show session fishing time under the indicator"] = "표시기 아래에 세션 낚시 시간 표시"
    L["Open the compact statistics with fishing mode"] = "낚시 모드와 함께 간단한 통계 열기"
    L["Pause the fishing timer while AFK"] = "자리 비움 중 낚시 타이머 일시 중지"
    L["Remind me about the next Fishing rank"] = "다음 낚시 등급 알림"
    L["Use auction prices for catch value"] = "어획 가치에 경매장 가격 사용"
    L["Zoom the camera while fishing"] = "낚시 중 카메라 확대"
    L["Show the minimap button"] = "미니맵 버튼 표시"
    L["not bound"] = "지정 안 됨"
    L["Keys"] = "키"
    L["Change them in Options -> Keybindings -> OneKeyFishing."] =
        "설정 -> 단축키 -> OneKeyFishing에서 변경하세요."
    L["WoW names punctuation keys (' ; [ , .) by keyboard language: bind them in both slots, once per language."] =
        "WoW는 문장 부호 키(' ; [ , .)를 키보드 언어에 따라 다르게 인식합니다. 언어마다 한 번씩, 두 칸 모두에 지정하세요."
    L["Features"] = "기능"
    L["Auto loot, bobber icon and gear changes apply the next time you enter fishing mode."] =
        "자동 획득, 찌 아이콘, 장비 변경은 다음에 낚시 모드를 켤 때 적용됩니다."
    L["Camera distance while fishing:"] = "낚시 중 카메라 거리:"
    L["Actions"] = "동작"
    L["Debug report"] = "디버그 보고서"
    L["Open statistics"] = "통계 열기"
    L["Reset indicator position"] = "표시기 위치 초기화"
    L["Fishing action: %s      Toggle fishing mode: %s"] = "낚시 동작: %s      낚시 모드 전환: %s"
    L["Remove"] = "제거"
    L["Fishing gear"] = "낚시 장비"
    L["Fishing pole"] = "낚싯대"
    L["Use the best pole automatically"] = "가장 좋은 낚싯대 자동 사용"
    L["Add an item"] = "아이템 추가"
    L["Your items"] = "내 아이템"
    L["Add all"] = "모두 추가"
    L["Lure hat"] = "미끼 모자"
    L["Slot taken by %s"] = "칸 사용 중: %s"
    L["No fishing gear in your bags."] = "가방에 낚시 장비가 없습니다."
    L["Add an item from Your items above, or Alt+Click it in your bags when this window is closed."] =
        "위의 '내 아이템'에서 아이템을 추가하거나, 이 창을 닫은 뒤 가방에서 Alt+클릭하세요."
    L["Alt+Click it again to remove it. You can also type an item's name."] = "다시 Alt+클릭하면 제거됩니다. 아이템 이름을 입력할 수도 있습니다."
    L["Add an item from Your items above, or type its name. Remove it with Remove in the list."] =
        "위의 '내 아이템'에서 아이템을 추가하거나 이름을 입력하세요. 목록의 '제거'로 제거할 수 있습니다."
    L["Alt+Click items to add or remove fishing gear"] = "아이템을 Alt+클릭하여 낚시 장비에 추가하거나 제거"
    L["Item not found. Check the name, or Alt+Click the item in your bags."] =
        "아이템을 찾을 수 없습니다. 이름을 확인하거나 가방에서 아이템을 Alt+클릭하세요."
    L["Item not found. Check the name."] = "아이템을 찾을 수 없습니다. 이름을 확인하세요."
    L["Add"] = "추가"
    L["Added %d item(s)."] = "아이템 %d개를 추가했습니다."
    L["No new items with a fishing bonus found."] = "낚시 보너스가 있는 새 아이템이 없습니다."
    L["Extra fishing gear"] = "추가 낚시 장비"
    L["No items yet."] = "아직 아이템이 없습니다."
    L["Chosen: %s (+%d)"] = "선택됨: %s (+%d)"
    L["Automatic, best in your bags: %s (+%d)"] = "자동, 가방에서 가장 좋은 것: %s (+%d)"
    L["Automatic: no fishing pole in your bags."] = "자동: 가방에 낚싯대가 없습니다."
    L["Settings cannot be opened in combat."] = "전투 중에는 설정을 열 수 없습니다."
    L["Settings panel is not available in this client."] = "이 클라이언트에서는 설정 창을 사용할 수 없습니다."
    L["Language:"] = "언어:"
    L["Interface language"] = "인터페이스 언어"
    L["Game client language"] = "게임 클라이언트 언어"
    L["Korean and Chinese may show as squares on a game client in another language."] =
        "다른 언어의 게임 클라이언트에서는 한국어와 중국어가 네모로 표시될 수 있습니다."
    L["Pick English to get a readable interface back."] = "English를 선택하면 읽을 수 있는 인터페이스로 돌아갑니다."
    L["The language changes after reloading the interface."] = "언어는 인터페이스를 다시 불러온 후 바뀝니다."
    L["Reload now"] = "지금 다시 불러오기"
    L["Later"] = "나중에"
    L["Yes"] = "예"
    L["No"] = "아니요"
    L["Cancel"] = "취소"

    -- UI/ItemHooks.lua
    L["OneKeyFishing: fishing gear (Alt+Click to remove)"] = "OneKeyFishing: 낚시 장비 (Alt+클릭으로 제거)"
    L["OneKeyFishing: fishing gear"] = "OneKeyFishing: 낚시 장비"
    L["OneKeyFishing: Alt+Click to add to fishing gear"] = "OneKeyFishing: Alt+클릭으로 낚시 장비에 추가"

    -- UI/Minimap.lua
    L["Pin: next Fishing rank"] = "핀: 다음 낚시 등급"
    L["Leave fishing mode"] = "낚시 모드 종료"
    L["Enter fishing mode"] = "낚시 모드 시작"
    L["Settings"] = "설정"
    L["Fishing mode: %s"] = "낚시 모드: %s"
    L["Fishing skill: %d/%d %s"] = "낚시 숙련도: %d/%d %s"
    L["Session: %d catches, %s"] = "세션: 어획 %d회, %s"
    L["Session: 1 catch, %s"] = "세션: 어획 1회, %s"
    L["Fishing key:"] = "낚시 키:"
    L["Toggle mode key:"] = "모드 전환 키:"
    L["How to use: press the toggle key, then the fishing key to cast,"] =
        "사용법: 전환 키를 누른 다음, 낚시 키를 눌러 찌를 던지고,"
    L["and the same key again when the bobber splashes."] = "찌가 첨벙거리면 같은 키를 다시 누르세요."
    L["Alt+Click items in your bags to add fishing gear."] = "가방의 아이템을 Alt+클릭하면 낚시 장비에 추가됩니다."
    L["Left-click: toggle fishing mode"] = "왼쪽 클릭: 낚시 모드 전환"
    L["Shift+Left-click: statistics"] = "Shift+왼쪽 클릭: 통계"
    L["Right-click: menu"] = "오른쪽 클릭: 메뉴"
    L["Drag: move this button"] = "끌기: 이 버튼 이동"

    -- Share.lua
    L["OneKeyFishing now shares your catches under a random ID with your guild, group and friends who use it."] =
        "이제 OneKeyFishing이 내 어획을 무작위 ID로 이 애드온을 쓰는 길드원, 파티원과 친구에게 공유합니다."
    L["No character names are sent, but the players you exchange with can tell which ID is yours."] =
        "캐릭터 이름은 보내지 않지만, 데이터를 교환하는 플레이어는 어떤 ID가 내 것인지 알 수 있습니다."
    L["Turn it off in Options -> AddOns -> OneKeyFishing -> Shared database."] =
        "설정 -> 애드온 -> OneKeyFishing -> 공유 데이터베이스에서 끌 수 있습니다."
    L["Got it"] = "확인"
    L["Shared database"] = "공유 데이터베이스"
    L["Shared catch database is off"] = "공유 어획 데이터베이스가 꺼져 있습니다"
    L["Waiting for you to read the notice"] = "안내를 읽을 때까지 기다리는 중"
    L["Exchange unavailable: the game refuses addon messages"] = "교환 불가: 게임이 애드온 메시지를 거부합니다"
    L["Exchange paused: in combat"] = "교환 일시 중지: 전투 중"
    L["Exchange paused: in an instance"] = "교환 일시 중지: 인스턴스 안"
    L["Exchange paused: loading screen"] = "교환 일시 중지: 로딩 화면"
    L["Exchange paused: the game restricts addon messages here"] = "교환 일시 중지: 이곳에서는 게임이 애드온 메시지를 제한합니다"
    L["Exchange paused: the game asked to slow down"] = "교환 일시 중지: 게임이 속도를 줄이라고 요청했습니다"
    L["Nobody to exchange with right now"] = "지금은 교환할 상대가 없습니다"
    L["Exchange: %d players, %s ago"] = "교환: %d명, %s 전"
    L["Exchange: 1 player, %s ago"] = "교환: 1명, %s 전"
    L["Exchange: waiting for the first exchange"] = "교환: 첫 교환을 기다리는 중"
    L["Bundled data: version %d, %d places"] = "기본 데이터: 버전 %d, 장소 %d곳"
    L["Records held: %d, %d places"] = "보유한 기록: %d개, 장소 %d곳"
    L["Players heard in the last hour: guild %d, group %d, friends %d, Battle.net %d"] =
        "지난 1시간 동안 확인된 플레이어: 길드 %d, 파티 %d, 친구 %d, Battle.net %d"
    L["Players exchanged with in the last hour: %d"] = "지난 1시간 동안 교환한 플레이어: %d"
    L["Last exchange: %s ago"] = "마지막 교환: %s 전"
    L["Last exchange: none yet"] = "마지막 교환: 아직 없음"
    L["Traffic in the last hour: %d KB"] = "지난 1시간 트래픽: %d KB"

    -- UI/Settings.lua: the Shared database page
    L["Use the shared catch database"] = "공유 어획 데이터베이스 사용"
    L["Your catches (items, counts, map cells, the average spot you fish from) are shared under a random ID."] =
        "내 어획(아이템, 수량, 지도 칸, 낚시한 평균 위치)은 무작위 ID로 공유됩니다."
    L["They go to addon users in your guild, group and friends list. No names or gear."] =
        "길드, 파티와 친구 목록의 애드온 사용자에게 전달됩니다. 이름과 장비는 보내지 않습니다."
    L["The players you exchange with can tell which ID is yours."] = "데이터를 교환하는 플레이어는 어떤 ID가 내 것인지 알 수 있습니다."
    L["Turned off: nothing is sent or received, and other players' data is not counted."] =
        "끄면: 아무것도 보내거나 받지 않으며, 다른 플레이어의 데이터는 계산하지 않습니다."

    -- UI/CatchHere.lua: other players' catches
    L["%d catches from %d players"] = "어획 %d회, 플레이어 %d명"

    -- UI/CatchHere.lua: items the game client does not know yet (part 3)
    L["Unknown item"] = "알 수 없는 아이템"
    L["The game has not shown this item yet."] = "게임에서 아직 이 아이템을 보여 주지 않았습니다."
    L["Reported by %d players on this map"] = "이 지도에서 보고한 플레이어: %d명"
    L["In the bundled data"] = "기본 데이터에 있음"
    L["Item ID: %d"] = "아이템 ID: %d"

    -- Channel.lua: the hidden public channel (part 3)
    L["OneKeyFishing left its hidden channel to free a chat channel slot. Try joining again."] =
        "OneKeyFishing이 채팅 채널 자리를 비우려고 숨겨진 채널에서 나갔습니다. 다시 참여해 보세요."

    -- UI/Settings.lua: the public channel (part 3)
    L["Use the public channel"] = "공개 채널 사용"
    L["With the public channel on, they also go to every other addon user, through a hidden chat channel."] =
        "공개 채널을 켜면 숨겨진 채팅 채널을 통해 다른 모든 애드온 사용자에게도 전달됩니다."
    L["Anyone who joins that channel by its name can see which characters in it use the addon."] =
        "이름으로 그 채널에 들어온 사람은 누구나 채널 안의 어떤 캐릭터가 이 애드온을 쓰는지 볼 수 있습니다."

    -- Share.lua: the public channel (part 3)
    L["OneKeyFishing now shares your catches under a random ID with other players who use it."] =
        "이제 OneKeyFishing이 내 어획을 무작위 ID로 이 애드온을 쓰는 다른 플레이어에게 공유합니다."
    L["It reaches your guild, group and friends, and anyone else through a hidden chat channel."] =
        "길드, 파티와 친구에게, 그리고 숨겨진 채팅 채널을 통해 그 밖의 누구에게나 전달됩니다."
    L["Public channel: in use"] = "공개 채널: 사용 중"
    L["Public channel: in use (fallback channel %d)"] = "공개 채널: 사용 중 (예비 채널 %d)"
    L["Public channel: off"] = "공개 채널: 꺼짐"
    L["Public channel: no free chat channel slot"] = "공개 채널: 빈 채팅 채널 자리가 없음"
    L["Public channel: locked or refused by the game"] = "공개 채널: 잠겼거나 게임이 거부함"
    L["Public channel: you left it, back at the next login"] = "공개 채널: 직접 나감, 다음 접속 때 다시 참여"
    L["Public channel: waiting"] = "공개 채널: 대기 중"
    L["Players heard in the last hour: guild %d, group %d, friends %d, Battle.net %d, channel %d"] =
        "지난 1시간 동안 확인된 플레이어: 길드 %d, 파티 %d, 친구 %d, Battle.net %d, 채널 %d"

    -- Catalog.lua: the catch catalog (part 4)
    L["Unknown zone (%d)"] = "알 수 없는 지역 (%d)"

    -- Catalog.lua: spots
    L["%s (%s)"] = "%s (%s)"
    L["No exact spot"] = "정확한 위치 없음"

    -- UI/CatalogTab.lua, UI/StatsFrame.lua, UI/CatchHere.lua: the catch catalog (part 4)
    L["Catch catalog"] = "낚시 도감"
    L["Search by item name"] = "아이템 이름으로 검색"
    L["Zones: %d"] = "지역: %d"
    L["Back"] = "뒤로"
    L["Place"] = "장소"
    L["Skill"] = "숙련도"
    L["Counting the catch..."] = "잡은 물고기를 집계하는 중..."
    L["Nothing has been caught yet."] = "아직 잡은 것이 없습니다."
    L["The catalog fills with your catches, the bundled data and, with sharing on, other players' catches."] =
        "도감은 내가 잡은 것, 기본 제공 데이터, 그리고 공유를 켜면 다른 플레이어가 잡은 것으로 채워집니다."
    L["You have not caught anything yet."] = "아직 아무것도 잡지 않았습니다."
    L["No item matches the search."] = "검색과 일치하는 아이템이 없습니다."
    L["No data for this item under these filters."] = "이 필터로는 이 아이템의 데이터가 없습니다."
    L["Click an item to see where else it is caught."] = "아이템을 클릭하면 다른 어디에서 잡히는지 볼 수 있습니다."

    -- UI/CatalogTab.lua: the map pin (part 4)
    L["Set a map pin here"] = "여기에 지도 핀 꽂기"

    -- Catalog.lua, UI/ItemHooks.lua, UI/Minimap.lua, UI/Settings.lua: catch chances in tooltips (part 4)
    L["%s (%d players)"] = "%s (플레이어 %d명)"
    L["Caught in:"] = "잡히는 곳:"
    L["Likely catch here:"] = "이곳에서 잡힐 만한 것:"
    L["Show catch chances in tooltips"] = "툴팁에 낚시 확률 표시"

    -- UI/CatchHere.lua, UI/CatalogTab.lua: the Water filter (part 4)
    L["Water: %s"] = "물: %s"
    L["Everywhere"] = "모든 곳"
    L["Open water"] = "탁 트인 물"
    L["Pools"] = "물고기 떼"
    -- Fishing/Sound.lua, UI/Settings.lua, UI/Minimap.lua: the fishing sounds (spec 013)
    L["Sound effects"] = "효과음"
    L["Play fishing sounds"] = "낚시 효과음 재생"
    L["A bell rings when you cast, and a sound plays when you hook."] = "던질 때 종이 울리고, 낚아챌 때 소리가 납니다."
    L["A notification follows when the loot holds an Uncommon or better item."] = "전리품에 고급 이상의 아이템이 있으면 알림음이 이어집니다."
    L["Only while fishing mode is on; silent in a fight."] = "낚시 모드에서만 재생되며, 전투 중에는 울리지 않습니다."
    L["Turn fishing sounds on"] = "낚시 효과음 켜기"
    L["Turn fishing sounds off"] = "낚시 효과음 끄기"
    -- UI/Settings.lua: the volume of the fishing sounds (spec 013)
    L["Volume"] = "음량"
    L["%d%%"] = "%d%%"
    -- UI/Settings.lua: game sound in the background while fishing (spec 013)
    L["Fishing sound in the background"] = "백그라운드에서도 낚시 소리"
    L["All game sound keeps playing while the game window is in the background."] =
        "게임 창이 백그라운드에 있어도 모든 게임 소리가 계속 재생됩니다."
    L["Only while fishing mode is on; your own game setting comes back when the mode ends."] =
        "낚시 모드에서만 적용되며, 모드가 끝나면 원래 게임 설정으로 돌아갑니다."
    -- UI/Settings.lua: the splash focus (spec 013)
    L["Splash focus while fishing"] = "낚시 중 물소리 강조"
    L["Music, ambience and dialog are silenced and sound effects raised, so the bobber's splash stands out."] =
        "음악, 환경음, 대화가 꺼지고 효과음이 커져서 찌의 물소리가 잘 들립니다."
    L["Lifted in a fight; everything comes back when fishing mode ends."] = "전투 중에는 해제되며, 낚시 모드가 끝나면 모두 원래대로 돌아갑니다."
    -- Item kinds (spec 014)
    L["Fish"] = "물고기"
    L["Containers"] = "보관함"
    L["Potions & drinks"] = "물약 및 음료"
    L["Reagents & herbs"] = "재료 및 약초"
    L["Other"] = "기타"
    L["Trophies"] = "트로피"
    L["Quest"] = "퀘스트 아이템"
    L["%s (%d/%d)"] = "%s (%d/%d)"
    L["New trophy: %s (%d/%d)"] = "새 트로피: %s (%d/%d)"
    L["Best places"] = "최고의 장소"
    L["Catalog"] = "카탈로그"
    L["Level"] = "레벨"
    L["No subzone"] = "하위 지역 없음"
    L["Safe for me: %s"] = "안전한 곳만: %s"
    L["A town of the Alliance"] = "얼라이언스 마을"
    L["A town of the Horde"] = "호드 마을"
    L["Every spot here is in a town of the other faction."] = "이곳의 모든 장소는 상대 진영의 마을에 있습니다."
    L["On"] = "켬"
    L["Off"] = "끔"
    L["Continent: %s"] = "대륙: %s"
    L["Nothing matches the filters."] = "필터에 맞는 항목이 없습니다."
    L["%d%% of the catch here has no price: the gold may be higher."] = "여기 낚시물의 %d%%는 가격이 없습니다: 실제 골드는 더 많을 수 있습니다."
    L["%s: %s chance, %s each, %d%% of the gold"] = "%s: 확률 %s, 개당 %s, 골드의 %d%%"
    L["Kinds: All"] = "종류: 전체"
    L["Kinds: %d of %d"] = "종류: %d/%d"
    L["The kind filter hides every item."] = "종류 필터가 모든 아이템을 숨깁니다."
    L["The kind filter hides the matches."] = "종류 필터가 검색 결과를 숨깁니다."
    L["Sort: %s"] = "정렬: %s"
    L["Name"] = "이름"
    L["No price"] = "가격 없음"

    -- Auctionator as a price source (specs/019-auctionator-prices): Auction.lua, Settings.lua, StatsFrame.lua
    L["Prices come from Auctionator."] = "가격은 Auctionator에서 가져옵니다."
    L["Auction prices"] = "경매장 가격"
    L["Take prices from Auctionator"] = "Auctionator의 가격 사용"
    L["Show the Fish tab on the auction house"] = "경매장에 '물고기' 탭 표시"
    L["The scan stays in the statistics window, the minimap menu and /okf scan."] =
        "검색은 통계 창, 미니맵 메뉴, /okf scan에서 계속 할 수 있습니다."
    L["Auctionator is not installed."] = "Auctionator가 설치되어 있지 않습니다."
    L["This version of Auctionator is not supported."] = "이 버전의 Auctionator는 지원되지 않습니다."
    L["Auctionator failed this session: the addon's own scan is in use."] =
        "이번 접속에서 Auctionator에 오류가 발생했습니다. 애드온 자체 검색을 사용합니다."
    L["Prices come from the addon's own scan (last scan %s)."] = "가격은 애드온 자체 검색에서 가져옵니다 (마지막 검색: %s)."
    L["Prices come from the addon's own scan (no scan yet)."] = "가격은 애드온 자체 검색에서 가져옵니다 (아직 검색 없음)."
    L["Auction prices are off: catch values use vendor prices."] = "경매장 가격이 꺼져 있습니다. 어획 가치는 상점 판매가를 사용합니다."
    L["Your catches: %d priced by Auctionator, %d by the addon's scan, %d at vendor price, %d without a price."] =
        "내 어획물: Auctionator 가격 %d개, 애드온 검색 가격 %d개, 상점 판매가만 %d개, 가격 없음 %d개."
    L["Values: higher of vendor and Auctionator price."] = "가치: 상점 판매가와 Auctionator 가격 중 높은 값."
    L["%d of your catches have no Auctionator price: run its scan."] =
        "어획물 %d개에 Auctionator 가격이 없습니다. Auctionator에서 검색을 실행하세요."

    -- Camp bonus tag and filter values (specs/020-camp-buffs): Catalog.lua
    L["Fishing Rack bonus"] = "낚시 건조대 보너스"
    L["Fishing Hut bonus"] = "낚시 오두막 보너스"
    L["Bonus catch: comes only with the buff of a Fishing Rack (Uncommon Fishing)."] =
        "보너스 어획: 낚시 건조대의 강화 효과(고급 낚시)가 있을 때만 잡힙니다."
    L["Bonus catch: comes only with the buff of a Fishing Hut (Rare Fishing)."] =
        "보너스 어획: 낚시 오두막의 강화 효과(희귀 낚시)가 있을 때만 잡힙니다."
    L["Bonus catch: comes only with the buff of a Fishing Rack or a Fishing Hut."] =
        "보너스 어획: 낚시 건조대나 낚시 오두막의 강화 효과가 있을 때만 잡힙니다."
    L["%s with the bonus"] = "보너스 시 %s"
    L["All catches"] = "모든 어획"
    L["No camp bonus"] = "야영 보너스 없음"
    L["Fishing Rack"] = "낚시 건조대"
    L["Fishing Hut"] = "낚시 오두막"

    -- The Camp bonus filter button (specs/020-camp-buffs): CatchHere.lua, CatalogTab.lua
    L["Camp bonus"] = "야영 보너스"
    L["Show the catches made with a camp bonus: the fishing buff of a Fishing Rack or a Fishing Hut by a campfire."] =
        "야영 보너스로 잡은 어획을 표시합니다: 모닥불 옆에 설치한 낚시 건조대나 낚시 오두막의 낚시 강화 효과입니다."
    L["\"No camp bonus\" also holds older catches for which the bonus is not known."] =
        "\"야영 보너스 없음\"에는 보너스 여부를 알 수 없는 예전 어획도 포함됩니다."

    -- The camp bonus notices and their setting (specs/020-camp-buffs): Camp.lua, Settings.lua
    L["The Fishing Rack bonus ends in 5 minutes."] = "낚시 건조대 보너스가 5분 후에 끝납니다."
    L["The Fishing Rack bonus has ended."] = "낚시 건조대 보너스가 끝났습니다."
    L["The Fishing Hut bonus ends in 5 minutes."] = "낚시 오두막 보너스가 5분 후에 끝납니다."
    L["The Fishing Hut bonus has ended."] = "낚시 오두막 보너스가 끝났습니다."
    L["Warn when a camp bonus is ending"] = "야영 보너스가 끝날 때 알림"

    -- The camp bonus rows of the statistics (specs/020-camp-buffs): StatsFrame.lua
    L["Casts with a camp bonus"] = "야영 보너스 중 던진 횟수"
    L["Bonus catches"] = "보너스 어획"

    -- The Camp bonus button and Bonus catches only (spec 020 follow-up): Catalog.lua, CatchHere.lua
    L["Bonus catches only"] = "보너스 어획만"
    L["Camp bonus: All"] = "야영 보너스: 전체"
    L["Camp bonus: No bonus"] = "야영 보너스: 없음"
    L["Camp bonus: Bonus only"] = "야영 보너스: 보너스만"
    L["Camp bonus: Rack"] = "야영 보너스: 건조대"
    L["Camp bonus: Hut"] = "야영 보너스: 오두막"
    L["No bonus catch has been recorded here yet."] = "이곳에서는 아직 보너스 어획이 기록되지 않았습니다."
    L["No bonus catch has been recorded yet."] = "아직 보너스 어획이 기록되지 않았습니다."

    -- Import and export (specs/027-import-export): UI/TransferPage.lua
    L["Import and export"] = "가져오기 및 내보내기"
    L["Import"] = "가져오기"
    L["Import a string"] = "문자열 가져오기"
    L["Export my data"] = "내 데이터 내보내기"
    L["Move catch data between players without both being online: export it, send the text, import it."] =
        "둘 다 접속하지 않아도 낚시 데이터를 주고받습니다: 내보내고, 텍스트를 보내고, 가져오세요."
    L["Imported data counts even with the shared database off."] = "가져온 데이터는 공유 데이터베이스가 꺼져 있어도 반영됩니다."
    L["Data you imported still counts."] = "가져온 데이터는 계속 반영됩니다."
    L["Preparing..."] = "준비 중..."
    L["Nothing to export yet: catch some fish first."] = "아직 내보낼 데이터가 없습니다: 먼저 물고기를 낚으세요."
    L["Your own data is still being prepared: choose Export my data again in a minute."] =
        "내 데이터를 아직 준비하는 중입니다: 1분 뒤에 내 데이터 내보내기를 다시 선택하세요."
    L["%d records, %d KB. Press Ctrl+C to copy, then paste it where the other player can read it."] =
        "기록 %d개, %d KB. Ctrl+C로 복사한 뒤 다른 플레이어가 읽을 수 있는 곳에 붙여 넣으세요."
    L["It holds anonymous IDs and catch counts per place, no names."] = "익명 ID와 장소별 낚시 횟수만 담기며, 이름은 없습니다."
    L["Importing: %d of %d records checked..."] = "가져오는 중: 기록 %d/%d개 확인..."
    L["Paste a string with Ctrl+V, then press Import."] = "Ctrl+V로 텍스트를 붙여 넣은 뒤 가져오기를 누르세요."
    L["Pasted %d KB. Press Import."] = "%d KB를 붙여 넣었습니다. 가져오기를 누르세요."
    L["No catch data found in the text."] = "텍스트에서 낚시 데이터를 찾지 못했습니다."
    L["The text is incomplete: copy the whole string again."] = "텍스트가 불완전합니다: 전체 텍스트를 다시 복사하세요."
    L["This string comes from a newer version of the addon: update OneKeyFishing."] =
        "이 텍스트는 더 새로운 버전의 애드온에서 왔습니다: OneKeyFishing을 업데이트하세요."
    L["The text is damaged: copy the whole string again."] = "텍스트가 손상되었습니다: 전체 텍스트를 다시 복사하세요."
    L["Imported: %d new, %d already known, %d your own, %d refused."] = "가져옴: 새 기록 %d개, 이미 있음 %d개, 내 기록 %d개, 거부 %d개."

    -- The Luremaster switch and its tooltip line (spec 028): Catalog.lua
    L["Luremaster: Off"] = "미끼의 대가: 끔"
    L["Luremaster: Rank 1"] = "미끼의 대가: 1등급"
    L["Luremaster: Rank 2"] = "미끼의 대가: 2등급"
    L["Without Luremaster: %s, with rank %d: %s"] = "미끼의 대가 없이: %s, %d등급: %s"

    -- The Luremaster button's menu and tooltip (spec 028): CatchHere.lua
    L["Rank %d"] = "%d등급"
    L["Rank %d (yours)"] = "%d등급 (내 등급)"
    L["Adds the extra fish of the Luremaster talent at the chosen rank to the chances, pieces and gold per hour."] =
        "선택한 등급의 미끼의 대가 특성이 주는 추가 물고기를 확률, 개수, 시간당 골드에 더합니다."

    -- The Luremaster rows of the statistics (spec 028): StatsFrame.lua
    L["Luremaster extra fish"] = "미끼의 대가 추가 물고기"
    L["Luremaster value"] = "미끼의 대가 가치"
    L["Extra pieces the Luremaster talent brought."] = "미끼의 대가 특성이 더 가져온 개수."
    L["Value of the extra pieces of the Luremaster talent."] = "미끼의 대가 특성으로 더 나온 개수의 가치."

    -- The Luremaster notice and its setting (spec 028): Fishing/Luremaster.lua, Settings.lua
    L["Luremaster works only with a lure on the pole, and there is none in your bags."] =
        "미끼의 대가는 낚싯대에 미끼가 있어야 작동하는데, 가방에 미끼가 없습니다."
    L["Warn when Luremaster has no lure"] = "미끼의 대가에 쓸 미끼가 없으면 알림"

    -- The notifications page, the toasts' place and the warning sound (spec 034): Settings.lua, Toast.lua
    L["Notifications"] = "알림"
    L["Warnings"] = "경고"
    L["Show a notice when nothing is caught"] = "아무것도 낚지 못했을 때 알림 표시"
    L["Show a notice for a new trophy"] = "새 트로피 알림 표시"
    L["Fishing sounds: %s. Warning sound: %s."] = "낚시 효과음: %s. 경고음: %s."
    L["Position"] = "위치"
    L["Move notifications"] = "알림 이동"
    L["Drag to place the notifications."] = "끌어서 알림 위치를 정하세요."
    L["A notice"] = "일반 알림"
    L["Good news"] = "좋은 소식"
    L["A warning"] = "경고 알림"
    L["Done"] = "완료"
    L["Reset"] = "초기화"
    L["Notifications cannot be moved in combat."] = "전투 중에는 알림을 옮길 수 없습니다."
    L["Play a sound with warnings"] = "경고와 함께 소리 재생"
    L["Red warnings (skill cap, camp bonus, Luremaster) play the game's warning sound. Silent in a fight."] =
        "숙련도 최대, 야영 보너스, 미끼의 대가에 대한 빨간 알림은 게임의 경고음을 재생합니다. 전투 중에는 소리가 나지 않습니다."
    L["now"] = "지금"
    L["in %d d"] = "%d일 후"
    L["in %d d %d h"] = "%d일 %d시간 후"
    L["in %d h"] = "%d시간 후"
    L["in %d h %d min"] = "%d시간 %d분 후"
    L["in %d min"] = "%d분 후"
    L["Extravaganza"] = "낚시 대회"
    L["Stranglethorn Fishing Extravaganza %s"] = "가시덤불 골짜기 낚시 대회: %s"
    L["The Extravaganza has begun"] = "낚시 대회가 시작되었습니다"
    L["The first winner is announced"] = "첫 번째 우승자가 발표되었습니다"
    L["The schools are gone; Riggle Bassbait takes fish until %s"] = "물고기 떼가 사라졌습니다. 리글 배스베이트가 %s까지 물고기를 받습니다"
    L["Master Angler"] = "낚시의 대가"
    L["Tastyfish %d/%d"] = "맛둥어 %d/%d"
    L["Bring them to Riggle"] = "리글에게 가져가세요"
    L["~%s to 40"] = "40마리까지 ~%s"
    L["%s left"] = "%s 남음"
    L["Riggle Bassbait"] = "리글 배스베이트"
    L["40 Speckled Tastyfish: bring them to Riggle Bassbait"] = "얼룩무늬 맛둥어 40마리: 리글 배스베이트에게 가져가세요"
    L["Master Angler until %s"] = "%s까지 낚시의 대가"
    L["The realm's time is not known yet"] = "서버 시간을 아직 알 수 없습니다"
    L["Next contest: %s (%s)"] = "다음 대회: %s (%s)"
    L["Extravaganza: %s"] = "낚시 대회: %s"
    L["The contest is on: %s left"] = "대회 진행 중: %s 남음"
    L["Extravaganza: on, %s left"] = "낚시 대회: 진행 중, %s 남음"
    L["Extravaganza: turn in until %s"] = "낚시 대회: %s까지 제출"
    L["Fishing %d or more keeps the fish from escaping."] = "낚시 숙련도 %d 이상이면 물고기를 놓치지 않습니다."
    L["Restart the game to finish the update."] = "업데이트를 마치려면 게임을 다시 시작하세요."
    L["Fishing skill %d"] = "낚시 숙련도 %d"
    L["No Fishing skill"] = "낚시 숙련도 없음"
    L["A fishing pole"] = "낚싯대"
    L["Buy a fishing pole from a fishing supplier"] = "낚시용품 상인에게서 낚싯대를 구입하세요"
    L["Lures: %d"] = "미끼: %d"
    L["Bring lures: they raise the catch"] = "미끼를 챙기세요: 어획량이 늘어납니다"
    L["Free bag slots: %d"] = "가방 빈칸: %d"
    L["Free at least %d bag slots"] = "가방 빈칸을 %d칸 이상 확보하세요"
    L["Stranglethorn Fishing Extravaganza"] = "가시덤불 골짜기 낚시 대회"
    L["Contest"] = "대회"
    L["Guide"] = "안내"
    L["Preparation"] = "준비"
    L["Where to fish"] = "낚시할 곳"
    L["Tastyfish"] = "맛둥어"
    L["No contest data yet"] = "아직 대회 정보가 없습니다"
    L["Speckled Tastyfish on the contest map: %d"] = "대회 지도의 얼룩무늬 맛둥어: %d"
    L["Rare fish in the bags: %s"] = "가방 속 희귀 물고기: %s"
    L["Winners heard on your layer: %d"] = "현재 레이어에서 들은 우승자: %d"
    L["Jang"] = "장"
    L["Fishbot 5000"] = "낚시봇 5000"
    L["takes the 40 Speckled Tastyfish"] = "얼룩무늬 맛둥어 40마리를 받습니다"
    L["trades the coins for prizes"] = "주화를 상품으로 교환해 줍니다"
    L["takes the rare fish"] = "희귀 물고기를 받습니다"
    L["Rules"] = "규칙"
    L["Catch 40 Speckled Tastyfish and bring them to Riggle Bassbait in Booty Bay."] =
        "얼룩무늬 맛둥어 40마리를 낚아 무법항의 리글 배스베이트에게 가져가세요."
    L["The first 250 players of each game mode win."] = "각 게임 모드의 처음 250명이 우승합니다."
    L["The schools show along the coast of Stranglethorn Vale on Sundays, 14:00 to 16:00 realm time."] =
        "일요일 서버 시간 14:00부터 16:00까지 가시덤불 골짜기 해안에 물고기 떼가 나타납니다."
    L["Riggle takes fish one hour longer. The Tastyfish expire after 4 hours."] =
        "리글은 한 시간 더 물고기를 받습니다. 맛둥어는 4시간 후에 사라집니다."
    L["Bring lures, set your Hearthstone in Booty Bay and free a few bag slots."] =
        "미끼를 챙기고, 귀환석을 무법항에 귀속하고, 가방 빈칸을 몇 칸 확보하세요."
    L["The coast has monsters, and on a PvP game mode other players."] = "해안에는 몬스터가 있고, PvP 게임 모드에서는 다른 플레이어도 있습니다."
    L["A farther camera shows more of the water: click %s or type %s."] =
        "카메라를 더 멀리 두면 물이 더 많이 보입니다: %s 버튼을 누르거나 %s 명령을 입력하세요."
    L["Water walking takes you to the schools on the water: %s."] = "수면 걷기로 물 위의 물고기 떼까지 갈 수 있습니다: %s."
    L["Farther camera"] = "더 먼 카메라"
    L["Default camera"] = "기본 카메라"
    L["Rare fish"] = "희귀 물고기"
    L["A rare contest fish can bite at the schools; Fishbot 5000 trades it for a reward."] =
        "물고기 떼에서 희귀한 대회 물고기가 낚일 수 있습니다. 낚시봇 5000이 보상으로 교환해 줍니다."
    L["Rewards"] = "보상"
    L["The winner gets the Arcanite Fishing Pole, an Extravagant Extravaganza Coin and a title."] =
        "우승자는 아케이나이트 낚싯대, 화려한 낚시 대회 주화, 칭호를 받습니다."
    L["Jang trades the coins for prizes and coin bags."] = "장은 주화를 상품과 주화 주머니로 교환해 줍니다."
    L["Rare fish and their rewards"] = "희귀 물고기와 보상"
    L["The winner's rewards, Jang's prizes and coin bags"] = "우승 보상, 장의 상품과 주화 주머니"
    L["Where the NPCs stand"] = "NPC 위치"
    L["Rare fish: %s! Fishbot 5000 gives %s for it. Expires in 4 h"] = "희귀 물고기: %s! 낚시봇 5000이 %s을(를) 줍니다. 4시간 후 사라집니다"
    L["Rare fish: %s! Expires in 4 h"] = "희귀 물고기: %s! 4시간 후 사라집니다"
    L["You are this week's Master Angler!"] = "이번 주의 낚시의 대가가 되었습니다!"
    L["Extravaganza helper"] = "낚시 대회 도우미"
    L["Notices, the Tastyfish counter, the pin on Riggle and the catch areas of the Sunday contest."] =
        "일요일 대회의 알림, 맛둥어 카운터, 리글 위치 표시, 낚시 구역."
    L["The window and /okf event work with the helper off too."] = "창과 /okf event는 도우미가 꺼져 있어도 작동합니다."
    L["Notices before the start"] = "시작 전 알림"
    L["A day, an hour, 30 minutes and 5 minutes before the start."] = "시작 하루 전, 한 시간 전, 30분 전, 5분 전."
    L["Notices during the contest"] = "대회 중 알림"
    L["The start, the first winner and the end."] = "시작, 첫 우승자, 종료."
    L["Show the Tastyfish counter under the indicator"] = "표시기 아래에 맛둥어 카운터 표시"
    L["During the contest in Stranglethorn Vale."] = "가시덤불 골짜기에서 대회 중에."
    L["Show the Tastyfish counter in the compact statistics"] = "간략 통계에 맛둥어 카운터 표시"
    L["During the contest in Stranglethorn Vale, and the title's end while it lasts."] =
        "가시덤불 골짜기에서 대회 중에, 그리고 칭호가 유지되는 동안 칭호 종료 시각."
    L["Pin Riggle at 40"] = "40마리에서 리글 위치 표시"
    L["Once per contest, when the bags first hold 40 Speckled Tastyfish."] = "대회마다 한 번, 가방에 처음으로 얼룩무늬 맛둥어 40마리가 모였을 때."
    L["Show catch areas on the maps"] = "지도에 낚시 구역 표시"
    L["Where players of the addon caught Speckled Tastyfish, on the world map and the minimap:"] =
        "애드온 사용자들이 얼룩무늬 맛둥어를 낚은 곳, 세계 지도와 미니맵에 표시:"
    L["Green: the most"] = "녹색: 가장 많음"
    L["Yellow: many"] = "노란색: 많음"
    L["Orange: some"] = "주황색: 조금"
    L["Red: few"] = "빨간색: 적음"
    L["Paler: from one player only"] = "흐린 색: 한 명의 플레이어만"
    L["On contest day"] = "대회 당일"
    L["Always"] = "항상"
    L["Sunday"] = "일요일"
    L["Monday"] = "월요일"
    L["Tuesday"] = "화요일"
    L["Wednesday"] = "수요일"
    L["Thursday"] = "목요일"
    L["Friday"] = "금요일"
    L["Saturday"] = "토요일"
    L["%d:%02d AM"] = "오전 %d:%02d"
    L["%d:%02d PM"] = "오후 %d:%02d"

    -- Fishing pools (spec 040)
    L["Fishing pools"] = "물고기 떼"
    L["Fishing pool notices"] = "물고기 떼 알림"
    L["Hover a fishing pool with the mouse before you cast: its catches are then counted apart."] =
        "던지기 전에 마우스를 물고기 떼 위에 올리세요. 그러면 그 어획이 따로 집계됩니다."
    L["Fishing pool nearby: %s"] = "근처 물고기 떼: %s"
    L["This zone has fishing pools."] = "이 지역에는 물고기 떼가 있습니다."
    L["This subzone has fishing pools."] = "이 하위 지역에는 물고기 떼가 있습니다."
    L["This spot has fishing pools."] = "이 장소에는 물고기 떼가 있습니다."
    L["Show fishing pools on the maps"] = "지도에 물고기 떼 표시"
    L["Fishing pools: %d spots"] = "물고기 떼: %d곳"
    L["Nearest fishing pool"] = "가장 가까운 물고기 떼"
    L["Confirmed by players"] = "플레이어가 확인함"
    L["Possible spot"] = "가능한 위치"
end)
