# Feature Specification: Collection Mode (an Optional Build)

**Feature Branch**: `044-performance` (the author's choice: no branch of its own, a separate commit after spec 044's)

**Created**: 2026-12-31

**Status**: Draft

**Input**: "Collection mode in this repository, so that no second one has to be kept: a switch in the local settings
file of the working copy adds it to the build installed from there. With the switch, a toggle appears in the settings
and in the minimap menu, off by default. Light, clean, translated into every language like the whole addon."

## What it is

Every release carries a bundled catch database, made from the records the maintainer's client gathered from other
players. An ordinary client gathers them slowly, by design: about 4 to 6 exchange sessions an hour in the game. Before a release the
maintainer needs the same records in an evening.

**Collection mode** makes one client ask more often, for a limited time:

- it starts a session with every player it hears whose data differs, instead of with some of them, and the pause between
  two session starts is 25 seconds instead of 2 minutes;
- while it runs, it offers only the player's own record, not the records of others it holds, and does not list those
  either;
- it may send 200 KB an hour instead of 50 KB, at the same pace; the own record goes only while half of that stays free,
  so that it cannot end the gathering;
- every other limit of the exchange stays: the pause before the same player is asked again, the size of a session, the
  flood limits, the silence in a fight.

A client that gathers for hours is often left alone, and the game logs out a character without input for 30 minutes.
**The reminder** calls the player back before that: the game's icon flashes in the taskbar, a sound rings and a chat
line says why. It only calls. It presses nothing, moves nothing and does not stop the logout; the player returns and
moves the character, or is logged out as usual.

Both are a tool for whoever prepares the bundled database, not a feature for players, so no released package holds them.

## Clarifications

### Session 2026-12-31

- Q: How does the mode reach only the one who needs it? → A: At build time: a switch in the local, never committed
  settings file adds it to the build installed from the working copy. No key and no hash in the game: the addon cannot
  read that file, and a check in open code protects nothing.
- Q: May the code and its description be public? → A: Yes, described as what it is. Anyone who builds the addon from
  source can turn it on; that is accepted.
- Q: What does it hold? → A: Collection mode and the reminder. No loggers and no test tools.
- Q: Does the reminder have a switch of its own? → A: No, it is on whenever collection mode is on.
- Q: Where is the toggle? → A: On a settings page of its own, the last one, and in the minimap menu.
- Q: Which commands? → A: `/okf collect` with its words; they do not exist without the switch.
- Q: Which languages? → A: All ten of the addon.
- Q: Where is it built? → A: On the branch of spec 044, as a separate commit.
- Q: The gathering stops after 20 minutes at 50 KB sent. May the limit be raised? → A: Yes, for the mode only, as far as
  the research allows: 200 KB an hour, and it no longer lists what it does not give. This needs a small change of the
  exchange itself.
- Q: Is 50 KB enough for the ordinary players? → A: Yes by the simulation; it stays (research R14).
- Q: What if the own record is large? → A: It goes only while half of the limit stays free; the rest is for gathering.
- Q: May a fifth file of the exchange change, so that a held back own record causes no repeated sessions? → A: Yes,
  `ShareNode.lua`.
- Q: When are spec 044's measurements taken? → A: After this feature, the baseline with 1.12.0 from CurseForge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The maintainer gathers the network's records in an evening (Priority: P1)

The maintainer sets the switch once, installs the addon from the working copy and turns collection mode on from the
minimap menu or the settings. The client gathers for two hours and then goes back to the ordinary exchange by itself.

**Why this priority**: it is the purpose of the feature; without it the bundled database needs many evenings.

**Independent Test**: install with the switch, turn the mode on, see the exchange's state report name it with its time
left, wait for the end, see the ordinary limits back.

**Acceptance Scenarios**:

1. **Given** a build with the switch, **When** the player has never touched the mode, **Then** it is off and the
   exchange behaves as in a release.
2. **Given** the mode is off, **When** the player turns it on by the menu, the page or the command, **Then** all three
   show it on with the same time left.
3. **Given** the mode is on, **When** a player is heard whose data differs and who is not in the pause after an earlier
   session, **Then** a session starts, one at a time, at least 25 seconds after the last start; a stranger of the
   public channel heard during a session or sooner than that is not remembered and waits for the next time it is heard.
4. **Given** the mode is on, **When** a session runs, **Then** no other player's record is sent, only the own one.
5. **Given** the mode is on, **When** its time is over or the player turns it off, **Then** the ordinary limits are back
   at once and a chat line says why it ended, how many records came and how many reminders rang.
6. **Given** the mode is on, **When** the interface is reloaded, **Then** it goes on with the time left; after a new
   login it is off.
7. **Given** the sharing of catches is off, **When** the player turns the mode on, **Then** it stays off and a chat line
   says why; sharing turned off while the mode runs ends it.
8. **Given** the mode is on and the client holds hundreds of records the others lack, **When** more than the ordinary 50
   KB were sent within the hour, **Then** sessions go on, up to 200 KB, and what it tells a peer names only the own
   records.
9. **Given** the mode is on and less than half of the 200 KB would be free after the own record, **When** a peer asks for
   it, **Then** it is held back, the peer's records still come, and the peer gets it in a later session once there is
   room.

---

### User Story 2 - No released package holds it (Priority: P1)

A player who installs the addon from a release gets nothing of this: no file, no text, no command, no menu entry, no
cost.

**Why this priority**: the network stays fair only while ordinary clients keep the ordinary limits, and players must not
carry code they cannot use.

**Independent Test**: build a release and an ordinary development package, with the switch set in the local settings
file, and compare their file lists and contents with the same builds without it: no difference.

**Acceptance Scenarios**:

1. **Given** the switch is set, **When** a release is built, locally or by the release service, **Then** it holds
   nothing of the mode.
2. **Given** the switch is not set, **When** the addon is installed from the working copy, **Then** the installed copy
   holds nothing of the mode.
3. **Given** the switch is set, **When** the addon is installed from the working copy, **Then** the installed copy holds
   the mode, and the installation says so.
4. **Given** a change that would let the mode's files into a released package, **When** the project's check runs,
   **Then** it fails and names the file.
5. **Given** the switch was set and is removed, **When** the addon is installed again, **Then** the mode is gone and the
   addon works as before.

---

### User Story 3 - The player is called back before the logout (Priority: P2)

The client gathers in the background. After 20 minutes without the player, about 5 minutes before the game starts its
logout, the reminder comes; it comes again when the game's own countdown starts.

**Why this priority**: without it a gathering often ends early, but the mode works without it.

**Independent Test**: with the mode on, leave the character alone; the reminder comes 20 minutes after the game marked
the character as away. With the mode off nothing comes.

**Acceptance Scenarios**:

1. **Given** the mode is on, **When** the character has been marked as away for 20 minutes, **Then** the reminder comes,
   once for that absence.
2. **Given** the mode is on, **When** the game starts its logout for inactivity, **Then** the reminder comes; when the
   character stays away after a stopped countdown, the next one comes 25 minutes later.
3. **Given** the player asked for the logout or the exit, **Then** no reminder comes.
4. **Given** the mode is off, **Then** no reminder comes and nothing is measured for one.
5. **Given** a reminder raised the game's volume, **When** it is over, **Then** the player's sound settings are back;
   also after a reload or a logout in between, and a setting the player changed by hand meanwhile stays.
6. **Given** the game's window is in the background, **When** the reminder comes, **Then** it is heard; the setting that
   allows it is kept on only while the mode is on, and the player's own value comes back after it, also when fishing
   mode uses the same setting.
7. **Given** the player wants to hear it, **When** they type the test command with the mode on, **Then** a test reminder
   comes 10 seconds later and is not counted.

---

### User Story 4 - The mode speaks the player's language (Priority: P2)

The page, the menu entry and the chat lines of the mode are shown in the language of the addon.

**Why this priority**: the author's requirement and the rule of the whole addon; the mode itself works without it.

**Independent Test**: switch the addon through its ten languages and read the page, the menu entry and the chat lines.

**Acceptance Scenarios**:

1. **Given** any of the ten languages, **When** the mode's page, menu entry or chat lines are shown, **Then** no text is
   in English but the names the addon never translates.
2. **Given** a text of the mode without one of its translations, **When** the project's check runs, **Then** it fails
   and names the text and the language.
3. **Given** a release, **Then** its translations hold no text of the mode.

### Edge Cases

- The mode is turned on while the character is already marked as away: since when is not known (nothing is measured
  while the mode is off), so the reminder comes a minute later, not at once.
- The mode was on at a logout and the addon is then installed without the switch: the sound settings are already the
  player's, because a logout puts them back.
- A reload while the character is away keeps the 20 minutes; a loading screen changes nothing.
- The mode is turned on while it runs: it gets the new length from now; its counts go on.
- Fishing mode starts or ends while the collection runs: neither loses its own sound setting nor leaves the other's.
- A length outside 30 minutes to 12 hours is brought to the nearest allowed one.
- A build without the switch finds the saved data of one with it: it ignores them, nothing fails.
- The mode ends with more than the ordinary 50 KB sent in the last hour: the ordinary limit holds at once, so the client
  sends nothing more until enough of that hour has passed.
- The own record is long (up to 32 KB) and new to everybody, as on another realm: the first players heard get it, then
  only the gathering goes on; the others get it later, in the ordinary exchange.
- Known limit: the game crashes with the mode on. The game writes saved variables only at a logout, a reload or the exit,
  so the player's values are lost; where the game itself kept the changed ones, the player sets them back by hand.
- The game does not know the call that flashes the icon, or refuses the sound: the chat line still comes.
- A second player nearby becomes away: nothing happens; only the own character counts.

## Requirements *(mandatory)*

### Functional Requirements

**The build**

- **FR-001**: The mode MUST be added only by the command that installs the addon from the working copy, and only when
  the switch is set in the local, never committed settings file or in the environment of that command. The example of
  that file MUST name the switch, off.
- **FR-002**: A release, a package built on demand and a linked working folder MUST NOT hold any file, text, command or
  saved field of the mode, whatever the switch says.
- **FR-003**: The project's check MUST fail when a file of the mode could reach a released package, and a test MUST
  prove that the released package's list holds nothing of the mode and that no tool that makes a package or a link knows
  the switch.
- **FR-004**: The installation MUST say whether the mode was added.

**The mode**

- **FR-005**: The mode MUST be off until the player turns it on, and off after every login; a reload keeps it with its
  time left.
- **FR-006**: The player MUST be able to turn it on and off on its settings page, in the minimap menu (the entry says
  what a click does, with the time) and by the command.
- **FR-007**: It MUST run for a set time, 2 hours by default, changed on the page in steps of 30 minutes or given with
  the command, and then end by itself.
- **FR-008**: While on, it MUST start sessions with every player heard whose data differs, at least 25 seconds apart
  (never left out by chance; one session at a time, a channel stranger heard in between waits for its next call), and send
  only the own record.
- **FR-009**: It MAY send up to 200 KB an hour instead of the ordinary 50 KB, at the ordinary pace; in what it tells
  a peer it MUST name only the own records. An own record MUST go only when at least half of the 200 KB is still free after
  it; a peer that did not get it for that reason gets it in a later session. Until there is room, and while neither side's
  data changed, no session is started with a peer that lacks nothing else. The mode MUST leave every other limit
  of the exchange as it is, and restore the ordinary rules at its end.
- **FR-010**: It MUST NOT start while sharing is off and MUST end at once when sharing is turned off.
- **FR-011**: Its state (on or off, the time left, records gained, reminders) MUST be shown on the page, by `/okf share`
  and in the debug report.

**The reminder**

- **FR-012**: While the mode is on, the reminder MUST come 20 minutes after the character was marked as away, once per
  absence (a minute after the mark is found, when its beginning is not known), and when the game starts its logout for
  inactivity; when the character stays away after that, again 25 minutes later.
- **FR-013**: The reminder MUST consist of the flashing icon, a sound rung three times and a chat line. The addon MUST
  NOT do anything that counts as the player's input, stop a logout or change the away mark.
- **FR-014**: No reminder MUST come for a logout or an exit the player asked for.
- **FR-015**: Every sound setting the reminder or the mode changes MUST be saved before the change and put back after
  it, as fishing mode's settings are.

**Commands, texts, documents**

- **FR-016**: `/okf collect` MUST turn the mode on or off, `/okf collect <minutes>` turn it on for that long, and `/okf
  collect stop`, `alarm` and `log` stop it, ring a test and print the log. Without the mode in the build, `/okf collect`
  MUST be an unknown command and absent from the help.
- **FR-017**: Every text of the page, the menu entry and the chat MUST be translated into all languages of the addon,
  and the project's check MUST cover them. The command's help, the debug report and the log stay English, as everywhere
  in the addon.
- **FR-018**: The log MUST keep the last 40 events of the mode (start, end, away, back, reminder, the game's logout
  countdown, the exit from the game or a reload) with the time and the number of records held, and no names.
- **FR-019**: The developer documents MUST describe the mode, its effect on the exchange, the switch and the reminder as
  they are. The player manual and the changelog do not mention it, because players do not get it.

**Cost**

- **FR-020**: While the mode is off, it MUST run no timer and ask the game nothing repeatedly, and its page MUST be made
  only when first opened.
- **FR-021**: An ordinary build MUST change only by what the exchange needs to offer the rules of FR-009. Nothing in it
  uses them, and without them the exchange MUST send exactly what it sent before.

### Key Entities

- **The switch**: a line of the local settings file; decides what an installation holds, never read in the game.
- **The collection's state**: the length, the end time, the number of records at the start, the reminders rung, the
  current absence, the log, and the sound settings to put back. Kept per account, on the player's computer only: never
  sent, never exported.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: The file list and the contents of a release are identical with the switch set and not set.
- **SC-002**: From the working copy to a running collection it takes one line in the settings file, one install command,
  a restart of the game and one click in it.
- **SC-003**: A network of simulated players shows the collecting client gaining records at least 2.5 times as fast as an
  ordinary one. One that already holds 500 records the others lack is not stopped by its sending limit in an hour of
  collecting, also when its own record is 25 KB or longer and new to everybody. No other client passes its own limits or ignores the collecting one.
- **SC-004**: With the mode off, two quiet minutes in the game show no more slow moments than the same build without it.
- **SC-005**: In a real absence the reminder is seen and heard with the game in the background, at least 4 minutes
  before the logout.
- **SC-006**: After every end of the mode (by time, by hand, by a reload or a logout) the
  player's sound settings are those from before it (the known limit in Edge Cases excepted).
- **SC-007**: In each of the ten languages no untranslated text of the mode is found.
- **SC-008**: One repository is enough to build, test and document everything the maintainer uses to prepare a release's
  database.

## Out of Scope

- A key, a password or any check of who the player is, in the game.
- Loggers and test tools for research in the game.
- Any way to stay in the game without the player.
- A collection mode for every player.
- Changes to the ordinary exchange or its limits (50 KB an hour stay enough for the players, research R14).

## Assumptions

- The switch is no protection: whoever builds the addon from source can set it. The network bears a few such clients,
  because each peer keeps its own limits.
- The addon's existing, documented points of extension (the exchange's session rules, the status line, the report's
  section, the menu entries, the settings page) are enough for the mode, its page and its texts. The exchange's session
  rules get one more, the hourly limit, and what "offer only the own record" means is widened (FR-009).
- The project's constitution says that shipped files live in the addon's folder, commands are declared in one file and
  frames live in the view layer. A part of the working copy that is never released needs these rules worded for it: an
  amendment is part of the plan (approved by the author on 2026-12-31).
- How the game marks a character as away (5 minutes without input) and starts its logout (25 minutes later, 20 seconds
  of countdown) was seen in the game on 2026-11-26, as was the reminder in the background.
- Earlier saved settings of the maintainer's own build are not taken over; the length is set again.
- The measurements spec 044 needs are taken after this feature, the baseline with 1.12.0 from CurseForge, both with a
  build without the mode (the author, 2026-12-31).
- The full test run passes before the commit, as for every change of code.
