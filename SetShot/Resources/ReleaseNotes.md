## 1.1.1

- **Fixed: renamed snapshots stuck on “Today”** — If you renamed a snapshot by adding a note to a name like “Today at 11:14 AM”, SetShot saved the word “Today” as part of the name, so it still said “Today” days later. The same thing happened with “Yesterday”. The Rename field now starts with the date, and names already saved that way show the right date and keep your note. Thanks to Simon for reporting this in TidBITS Talk.

- **Fixed: Time Machine disks reported as removed** — On a Mac that backs up to two or more Time Machine disks, a comparison could say that one had been removed when it was still set up. It depended on which disk Time Machine had backed up to last. Comparisons that use your existing snapshots are fixed too, but entries already in the Journal stay until you delete them.

- **One row for each Time Machine disk** — Adding or removing a backup disk used to fill three rows with the same long description. Now there's one row, with the disk's name.

- **Fixed: missing commands when Control-clicking text** — In a comparison or the Journal, Control-clicking the text in a row showed only the standard text commands, so you had to click an empty part of the row to find **Ignore Changes to This Setting**. The menu now includes SetShot's commands wherever you click in the row. In the Journal, you can also Control-click anywhere across a date header, and pressing Return saves a note. Props to Robert Mohns for turning me on to the fix.

- **Fixed: Settings command with no window open** — Choosing **SetShot → Settings** did nothing if you had closed the main window. It now opens the window and shows Settings. Jonathan Young gets the Subtle Bug Identification of the Week award for noticing this.

- **Fixed: launching without a window** — If you quit SetShot with its window closed, and it later launched in the background, no window appeared. Now one does, except when SetShot is taking a scheduled snapshot.

## 1.1

- **Ignore a single setting** — If a setting keeps turning up in comparisons and you don't care about it, Control-click it in a comparison or the Journal and choose **Ignore Changes to This Setting**. SetShot then leaves it out of comparisons, the Journal, and notifications. Settings you've ignored are listed in the Ignored Changes section of Settings, where you can click **Stop Ignoring** to start reporting a setting again.

- **Ignore wallpaper changes** — A new switch in the Ignored Changes section of Settings leaves out changes to the wallpaper picture and how it fills the screen. Changes to the screen saver are still reported.

- **Auto appearance no longer shows as a change** — With Appearance set to Auto, macOS switches between Light and Dark Mode on its own, so two snapshots taken at different times of day showed a Light or Dark change you never made. When Auto is on in both snapshots, SetShot now leaves that row out. Turning Auto on or off still appears.

- **Scheduled snapshots report why they can't be set up** — If SetShot can't save the schedule, probably due to wacky permissions, it now shows the reason under the Take Automatic Snapshots switch. When the cause is a LaunchAgents folder that another app's installer left owned by root, the message gives the Terminal command that fixes it.

- **Privacy permissions on macOS 27** — macOS 27 keeps the list of apps that can use the camera, microphone, contacts, Automation, and similar permissions where no other app can read it, even with Full Disk Access. Comparing a snapshot from before the upgrade with one taken after it reported every one of those permissions as revoked. SetShot now leaves them out of such a comparison and explains why, and Settings says what it can still detect: which apps have Full Disk Access, can control your Mac, or can record the screen.

- **Full Disk Access on macOS 27.3** — Turning on Full Disk Access for SetShot in macOS 27.3 brings up two new dialogs. Settings and the documentation now explain them: click **Bypass System Protections** in the first, then click **OK** next to each item in the second so it changes to **Undo**, and click **Turn On Full Disk Access**.

- **Time Machine settings without Full Disk Access** — Snapshots taken without Full Disk Access left out Time Machine's settings, such as whether backups run automatically. SetShot now reads them either way. If SetShot doesn't have Full Disk Access, a comparison with a snapshot from an earlier version lists them as added.

- **What Full Disk Access is for** — Settings now lists what Full Disk Access lets SetShot capture: login items, Focus, the settings for Messages, Mail, Contacts, and Home, and which apps have certain permissions.

- **System & App Protection Override in macOS 27.3** — macOS 27.3 lets you limit which apps another app can control. With Full Disk Access, SetShot now reports each of those apps, and whether control is allowed at any time or only after asking.

- **No false Full Disk Access changes after updating to macOS 27.3** — Earlier versions of macOS listed apps that had tried and failed to read protected files in the Full Disk Access list, with their switches off. macOS 27.3 removes them, which made a comparison across the update report each one as a change. SetShot now leaves those out.

- **Firewall changes are tracked** — SetShot now reports changes to the firewall's options, such as stealth mode, and to which apps can receive incoming connections. Recent versions of macOS no longer store these settings where SetShot used to look, so it missed them.

- **Clearer Time Machine rows** — Comparing against a snapshot taken before Time Machine was set up, such as the baseline, showed a row reading “No destinations configured. → (none)”, which looked as though your backup disk had gone. That row is gone, and a backup disk that wasn't there before now reads “No backup disk” instead of “(none)”.

## 1.0.1

- **Compare automatically after each snapshot** — Click **Take Snapshot**, and as soon as the snapshot is saved, SetShot compares it with the one before it and opens the results. You no longer need to select two snapshots and click **Compare** to see what you just changed. Your first snapshot is compared with the baseline for your version of macOS. If you'd rather choose comparisons yourself, turn off **Automatically compare each new snapshot with the preceding one** in Settings.

- **Show in Finder** — Control-click a snapshot and choose **Show in Finder** to open the snapshots folder with that snapshot's file selected. The main reason to do this is if I ask you for some snapshots while troubleshooting.

- **Pointer colors are tracked** — Changing the pointer fill or outline color in System Settings → Accessibility → Display now appears, with the before and after colors shown as hex codes.

- **Fixed: snapshots missing from the list** — On some Macs, snapshots were saved but never appeared in the Snapshots list. The problem turned out to be some sort of clock/region settings that caused SetShot to write snapshot names with a timestamp format it didn't expect. Names now use a fixed form, and snapshots saved under the old names reappear. Thanks to Stephen Kawalko for the report and the details that pinned it down.

- **Fixed: comparisons that found nothing** — On some Macs, every comparison showed no changes at all. The problem was that if only one setting held an invisible null character, the tool SetShot uses to compare snapshots treated them as unreadable. SetShot now ignores such characters when comparing. And if the step that hides macOS noise ever fails, a comparison now shows everything it found with a warning and hides the Submit buttons so the noise doesn't end up in the submissions queue. Thanks to Joe Bayly for the report and for running the test that found the cause.

- **Fixed: unreadable Compare button** — With Increase Contrast turned on in macOS 15 Sequoia, the Compare button stayed blue while it was unavailable, with black text that was nearly impossible to read. Until you select two snapshots, it's now a plain gray button, as unavailable buttons usually are. Thanks to betalogue for the report.

## 1.0

- **SetShot 1.0** — SetShot is ready for official release! Thanks to everyone who tested it and sent submissions, feedback, and bug reports along the way. Keep the feedback coming! I have ideas for additional things to add to SetShot, and I'm open to suggestions from the peanut gallery.

- **Works with VoiceOver** — VoiceOver users can now select and compare snapshots. Each snapshot in the list responds to VO-Space like a click, and SetShot announces what's selected after each change. Thanks to Scott-H5 for finding and fixing the problem.

- **Use as Before and Use as After** — Control-click a snapshot and choose **Use as Before** or **Use as After** to pick which side of the comparison it's on, the same as Command-click and Shift-click. VoiceOver users can find both in the Actions rotor.

## 1.0b34

- **Steadier tab bar** — Ugh! The Snapshots, Journal, Settings, and About buttons at the top of the window no longer widen and shrink each time you switch between them.

- **Faster Journal** — Switching to the Journal no longer stalls with a spinning pizza of death when the Journal holds thousands of entries.

## 1.0b33

- **Works without an Internet connection** — SetShot now includes a copy of its knowledge base, so it can describe the changes it finds even when it can't reach the Internet, such as on a first launch with the network off. It still downloads newer versions of the knowledge base when it can.

- **New domain for updates and submissions** — Update checks, knowledge base downloads, submissions, and support messages now go to setshot.tidbits.com. If anything seems off with Check for Updates, sending submissions, or Contact Support, please let me know.

## 1.0b32

- **SetShot 1.0 coming soon!** — I would like to release the official SetShot 1.0 next week, so please use the new Contact Support option in the Help menu to send me any bugs, questions, or other feedback about things that would be good to do before releasing 1.0. Bigger suggestions are always welcome, but I'll hold off on those for now.

- **Fixed: automatic update checks** — SetShot was meant to check for updates on each launch, but the check was being dropped, so new versions appeared only when you chose Check for Updates. SetShot now checks when it opens and once a day while it's running. Because earlier versions can't check on their own, choose SetShot → Check for Updates once to get this one.

## 1.0b31

- **Contact Support from the Help menu** — Help → Contact Support sends a question, bug report, or suggestion directly from SetShot, with no account needed. Add your name and email address if you'd like a reply, and choose whether to include your SetShot and macOS versions and other details about your Mac, all of which are shown before you send.

- **Ignore screenshot settings changes** — The Screenshot tool remembers whether you last took a screenshot or a screen recording, and whether you captured the whole screen, a window, or a selection, so taking a screenshot often changed those settings. A new switch in Settings → Ignored Changes leaves them out of comparisons, the Journal, and notifications. Where screenshots are saved and the other Options settings are still reported.

- **Ignore DNS changes from switching networks** — Every network you join automatically hands out its own DNS servers, so changing networks reported DNS changes each time. A new switch in Settings → Ignored Changes hides them. Regardless, SetShot still records manually set DNS servers and search domains to identify intentional changes, and those made by malicious apps trying to redirect your lookups.

- **FaceTime microphone** — FaceTime's microphone is now identified with the device's name, and it is included in the "Ignore changes to sound input and output devices" option in Settings.

- **Siri's trigger phrase reads as one choice** — macOS stores Siri → Requests as a switch plus a phrase, so changing phrases could show up as two rows. SetShot now reports the choice as it appears in System Settings: “Siri” or “Hey Siri”, “Hey Siri”, or Off.

## 1.0b30

- **Ignore sound device changes** — Connecting or disconnecting AirPods switches the Mac's microphone and speakers, so those changes showed up repeatedly. A new Ignored Changes section in Settings lets you leave them out of comparisons, the Journal, and notifications. Journal entries already recorded for them are hidden while the option is on. Let me know if you have other legitimate but chatty settings that should be added to this Ignored Changes section.

- **Fixed: the Journal skipped settings changed back and forth** — If you changed a setting, changed it back, and later made the same change again, the Journal recorded only the first time, so later snapshots with that change showed no description in the snapshot list. Switching audio output to AirPods and back was enough to trigger it. The Journal now records each change, while still recording a change only once when comparisons overlap. Entries skipped before this update aren't restored automatically; comparing those snapshots again adds them.

- **Removed items say so** — Launch agents, launch daemons, system extensions and configuration profiles are recorded only by being present, so a removed one used to show "installed → (none)". It now reads "Installed → Removed", and a new one reads "Not installed → Installed".

## 1.0b29

- **Fixed: automatic snapshots stopped running** — In 1.0b27 and 1.0b28, a change meant to reject command-line options SetShot didn't recognize also rejected the one macOS uses to start an automatic snapshot. Automatic snapshots work again with this update. The first scheduled snapshot after updating compares against your last snapshot from before 1.0b27, so it may show several weeks of changes at once.

- **Login Items & Extensions switches are now captured** — Turning off an item under Background App Activity in System Settings → General → Login Items & Extensions leaves the item installed, so SetShot saw items appear and disappear but never noticed them being switched off or on. SetShot now reads the list macOS keeps of those switches and reports each item as allowed or not allowed. This feature needs the Full Disk Access permission.

- **Fixed: account names still appeared as managed settings** — 1.0b28 stopped new snapshots from listing other accounts' short names as managed preference domains, but a comparison against an older snapshot still showed them, and so did a comparison against the built-in macOS 27 baseline, which was captured before the fix. SetShot now ignores those lines from older snapshots, and the baseline no longer contains them.

## 1.0b28

- **macOS 27 Golden Gate is supported** — SetShot ships with a Golden Gate baseline alongside the Sequoia and Tahoe ones, so a first comparison on macOS 27 has something current to compare against. Plus, SetShot now recognizes additional keys that are new in Golden Gate, although it's always possible there are more, so keep those feedback submissions coming.

- **Wallpaper changes no longer flood a comparison** — For various reasons that are too tedious to describe, setting different wallpapers on multiple screens would result in numerous settings changes that were mostly just chatter.

- **Settings that switch off by deleting their key read correctly** — Several macOS 27 settings write a value when on and remove the key entirely when off, rather than writing zero. That's now handled correctly.

- **Rows for the default browser, mail client and RSS reader show that app's icon** — Previously, they had no icon at all, because the choice is made in the app rather than in System Settings, so there was no pane to take one from.

- **Submissions record which version made them** — A feedback submission now contains the SetShot build and knowledge base version, so I can tell when a report is the same as something that was already fixed in an earlier app or knowledge base update.

- **Permissions are attributed properly** — A comparison now says which app an Automation grant lets control which other app, rather than running both names together. Grants for files in a cloud provider name the provider — iCloud Drive, Dropbox, Google Drive — instead of the identifier of the extension behind it.

- **Fixed: another account's name was reported as a setting** — On a Mac with a second user, SetShot incorrectly listed that account's short name as though it were a preference domain under management.

- **Fixed: Submit Feedback marked rows you had not commented on** — When one knowledge base entry covers many rows, submitting feedback about one row marked all of them as sent, which was weird. 

- **A great deal more is described** — The knowledge base has gone from version 176 to 231. Among those changes are our new or improved entries for every Magic Mouse setting; the Menu Bar modules; the macOS 27 Appearance settings for Liquid Glass, icon style, and folder color; and the Analytics & Improvements switches.

## 1.0b27

- **SetShot offers to move itself to Applications** — If you unzip SetShot and open it from the Downloads folder, macOS runs it from a randomly named copy that it deletes afterward — this "translocation" increases security. Neither automatic snapshots nor updates can work from a translocated copy, so SetShot now spots this at launch and offers to move itself to your Applications folder and reopen from there. Until it has been moved, automatic snapshots and Check for Updates are switched off rather than appearing to work. Thanks to Beatrix Willius for the suggestion.

- **SetShot now distributed via disk image** — Although you can continue to download the Zip-compressed file from GitHub for now, SetShot is now primarily distributed as a disk image. Opening the download shows SetShot, an arrow, and a symlink to your Applications folder in the classic "Drag this to your Applications folder" approach. Doing so avoids the translocation problem above.

- **Snapshots are faster** — SetShot reads about 500 preference files, and it had been launching a fresh copy of itself for each one — nearly a thousand processes to read a megabyte and a half of settings. It now reads them all in one pass. The gain is larger on slower Macs, where starting a process costs more.

- **Comparisons are faster** — Comparing against a built-in baseline in particular could be quite slow and is now notably quicker. The list of things SetShot ignores as noise has grown to some 800 patterns, and checking every line against all of them in one pass was most of the wait; it now runs across all your Mac's cores.

- **Capturing and comparing can be canceled** — Although capturing and comparing snapshots are faster, they're not instant, so you might want to cancel if you clicked accidentally. Press Escape, Command-period (for old Mac users), or Control-C (for Unix users) while the Capturing or Comparing spinner is showing to stop the process. Thanks to Beatrix Willius for the suggestion.

- **Export as Markdown** — The Export HTML button in comparisons and in the Journal has now transmogrified into an Export menu offering HTML or Markdown. The Markdown is plain text with a checkbox for each change, so it reads in any editor and can be compared between two Macs to see what differs. Suggested by Chris Pepper.

- **Exports are named after the Mac and the date** — Comparison and Journal exports now include the computer name and a sortable date, so exports from two Macs can live in the same folder. Another one from Chris Pepper.

- **Release notes appear when an update is offered** — The update window now shows the release notes in a scrolling panel so you can see what's new before installing. What a concept.

- **Comparison windows no longer hide each other's titles** — Opening several comparisons stacked them slightly too tightly, so each new window covered some of the title of the one behind it. Each now sits a full title bar below the last.

- **About shows when the build was made** — The About window now shows the date the build was made, which I needed to differentiate between test builds. You probably don't care.

- **Settings has a menu item** — John Gruber and Simon both gave me friendly grief about how an app designed to report on settings lacked a Settings menu item. I had left it out because Settings has its own view in the main window, but there's now a SetShot → Settings menu item with the usual Command-comma shortcut. The shortcut had been there before to assuage your muscle memory, but now the SetShot menu looks right, too.

- **The View menu is gone** — Beatrix Willius pointed out that the contents of the default View menu were of no utility. Doh! It's now an ex-menu.

- **Escape clears search fields** — In the Journal, About, and Release Notes search fields, pressing Escape now empties the field, the same as clicking the x beside it. Chris Pepper, you're welcome.

- **Refined app icon** — Scott pointed out some crudeness in the ChatGPT-generated SetShot icon. I scolded ChatGPT into improving it so it's the same size as other Mac icons and a little smoother.

- **Fixed: submissions failed with no explanation** — SetShot would refuse a submission whose notes contained a link, text in angle brackets, or more than 1000 characters, saying only, "Submission failed. Please try again." SetShot now checks before sending and says what to change.

- **Comparisons across versions are flagged** — It was necessary to change the snapshot format in a way that messes with comparisons. Snapshots now record which capture format they used: format 1 for b26 and earlier and format 2 for b27. Comparing a format 1 snapshot against a format 2 snapshot shows a note explaining that some of the changes are the older snapshot recording the same settings in an older way, rather than anything on your Mac changing.

- **The built-in baselines are current** — The baselines a first snapshot is compared against have been recaptured on macOS 15.7.9 and macOS 26.6.2, so a first comparison no longer reports those same cross-version differences.

- **Privacy permissions are now tracked** — SetShot reports when an app gains or loses Full Disk Access, Media & Apple Music, camera, microphone, contacts, screen recording, accessibility, and around twenty other permissions, naming the app and the permission. This needs Full Disk Access for SetShot itself, made easier with a new button in Settings → Optional Data Sources, suggested by Chris Pepper.

- **Fixed: Music and TV settings stopped being captured after granting access** — Granting Media & Apple Music left capture switched off until you happened to open SetShot's Settings. It now follows the permission directly. There is also a button to reopen that pane once you have answered the prompt, which previously left no way back.

- **Security settings are now tracked** — System Integrity Protection, Gatekeeper, FileVault and the firewall were captured in every snapshot but recorded in a form SetShot could not read back, so they never appeared in a comparison — except the firewall, which appeared as two entries with garbled names instead of one change. All four report properly now, as do the time zone and the network time server, which suffered from the same problem.

- **Wallpaper and screen saver changes are now tracked** — Including per-display wallpapers, which is what you get when "Show on all Spaces" is turned off. Built-in wallpapers and aerials show their names — Sequoia Sunrise, Palau Jellies — instead of file paths or asset identifiers, displays are named the way System Settings names them, and placement reads Fill Screen or Center rather than a number.

- **Sound output and input devices are tracked** — macOS keeps no record on disk of which device sound plays through and records from — the audio preference files hold per-device settings, but nothing naming the active one — so connecting AirPods could switch every Sound setting on screen while a comparison reported nothing. Sound settings change whenever a device is connected or disconnected, not just when you choose one.

- **VPNs and other network connections are now tracked** — A VPN added by software — Tailscale, for instance — never showed up, because the network services SetShot read are the hardware ones and a VPN is not among them. Thanks to Brian Matthews for reporting this. Every service System Settings lists under Network → VPN is now reported by name, with its kind and whether it is switched on, so anything you didn't set up is visible. The kind is relevant because not everything listed there is a VPN.

- **More settings tracked** — The default Web browser and email client, launch agents and daemons, DNS servers, proxies and network services, Time Machine destinations, system extensions, configuration profiles, and whether the startup chime plays are now recorded.

- **Fixed: audio plug-ins produced tens of thousands of spurious changes** — On a Mac with Audio Unit plug-ins installed, macOS keeps a cache describing what each one can do, and rescanning the plug-ins renumbers the whole file. Mark Nagata's first comparison reported 33,000 changes, and all but a few thousand were that cache. None of those cache changes were settings, and now they're all ignored.

- **Fixed: energy settings looked like they changed when you unplugged** — On a laptop, every energy setting that differs between battery and the power adapter appeared to change the moment the power cord was unplugged. Both profiles are now captured separately and labeled "on battery" and "on the power adapter", so switching power sources changes nothing and each profile's setting is reported in its own right. The caveats added in b25 and b26 warning that these settings could look changed just from switching power sources are gone, along with the duplicate rows that reported the same energy setting twice. Desktop Macs, which have only one profile, no longer see the battery settings at all.

- **Fixed: one wallpaper change reported once per Space** — With "Show on all Spaces" turned on, macOS writes the same wallpaper into every Space, so changing it produced an identical "Wallpaper on Built-in Display" entry for each Space you had open. Spaces that recorded the same before and after now collapse to one entry per display; Spaces that genuinely held different wallpapers still report separately. Some of those entries also showed a raw key instead of a description, because the entry macOS writes as the default across Spaces has no Space identifier and the description could not read it.

- **Fixed: swapping an aerial for a photo read as two changes** — A wallpaper is stored either as an aerial's identifier or as a picture file, never both, so replacing one kind with the other reported the old one disappearing and the new one appearing as separate entries, each blank on one side. They now read as the one change they are — "Wallpaper on Studio Display: California State Route 58, Carrizo Plain, California → IMG_3115" — with the aerial named on the left.

- **Fixed: a Time Machine disk unmounting looked like a settings change** — Where a backup disk happens to be mounted is state, not a setting, but unplugging one reported the mount point vanishing and coming back. A destination actually being added or removed still shows.

- **Permission changes no longer bury a comparison** — Granting or revoking Full Disk Access or Media & Apple Music changes what SetShot can read, not what is set on your Mac. Revoking Full Disk Access used to report Time Machine as switched off and Mail's settings as wiped; turning off Media & Apple Music reported numerous Music and TV settings as deleted. SetShot now reports the permission change itself and says that anything appearing in only one snapshot reflects what it could read.

- **Clearer values throughout** — Trackpad click pressure, Full Keyboard Access, the dictation shortcut, notification sort order, the battery indicator and around twenty other settings show the names System Settings uses instead of raw numbers, and apps show their names instead of bundle identifiers. A setting that exists several times over — DNS servers, firewall entries, Time Machine destinations — now says which one of them a change is about rather than ending in a bare number.

- **macOS 27 betas are quieter** — A cache of game metadata, menu bar analytics, Spotlight evaluation counters and a handful of timestamps that macOS 27 rewrites on its own were turning up as changes in every comparison. They are ignored now. Full macOS 27 support will come after Apple officially releases it.

- **Fixed: the folder for new Finder windows showed the wrong value** — When set to a custom folder, both sides of a comparison showed today's folder rather than what each snapshot recorded, so changing from one custom folder to another reported nothing at all.

- **Fixed: a one-minute sleep timer read as "On"** — Setting a display or computer sleep timer to 1 minute showed the value as "On" rather than the number, because a setting whose zero means "Never" was still being treated as an on/off switch for its other values. Full Keyboard Access had the same problem with one of its modes.

- **Knowledge base updates** — Added around 130 new entries covering privacy permissions, security status, wallpaper, network configuration, and background items. Corrected mislabeled battery indicator values, the Notification Center sort order and Stage Manager grouping, the Lock Screen password hint, and menu bar clock and battery entries that showed no icon. Improved descriptions of the system font settings, Finder's Quit menu item, grammatical gender, the Spoken Content voice, the TV app appearance, and the Mail sender-domain list. Suppressed noise from analytics timestamps, transient Finder view settings, per-Space wallpaper duplication, and several daemon flags. Restructured the energy settings so each is recorded per power profile, and retired the duplicate entries that reported the same setting from a second source. Corrected the color filter values and the wallpaper scope labels. Added the Dock's Assign To, which records the desktop an app opens on, and Finder's sidebar visibility. Reworded the DNS server entry. Suppressed the Finder sidebar section states, the sidebar width, and two Mail keys that named a setting with no interface to reach it.

## 1.0b26

- **Update checking now happens only at launch** — Previously, SetShot checked at launch plus on a recurring hourly timer; now it's launch only, since the app is normally opened and closed rather than left running in the background.

- **Updated Sparkle to 2.9.5** — Includes the latest stability and security improvements to the update framework.

- **Fixed: Before/After didn't follow "Show oldest first"** — With that setting enabled, the topmost and bottommost selected snapshots kept the default newest-first roles, so the topmost selection could end up mislabeled After instead of Before. Before/After now correctly flips along with the display order.

- **Knowledge base updates** — Extended the "can look changed just from switching power sources" caveat to nine more Battery → Options settings (computer sleep, display sleep, wake for network access, and others) beyond the one originally reported; suppressed noise from AppKit's automatic menu-item-disabled state, rotating Find My push-notification tokens, and internal on-device speech recognition asset allocation.

## 1.0b25

- **Fixed: Scheduled snapshot summaries sometimes missing** — Scheduled snapshots run as a separate background process, so if SetShot's window was already open, the snapshot list wouldn't show the new comparison's summary until you manually compared that pair — just the bare change count. The list now refreshes summaries whenever the app comes to the foreground.

- **Knowledge base updates** — Fixed the Sound Effects output device and "Allow notifications when the display is sleeping" settings, which were displaying values that didn't match System Settings; added human-readable values for the Zoom scroll-wheel modifier key and suppressed its trackpad-domain duplicate; noted that Battery → Options settings (like hard disk sleep) can look changed just from switching between battery and being plugged in; noted that the default Finder window view can change just from browsing a folder in a different view, not only from deliberately setting a new default; suppressed noise from an internal MDM poll-timer value, a hidden QUIC/HTTP-3 network preference, and an Accessibility key-repeat timing value.

## 1.0b24

- **Recognized changes are no longer hidden** — Settings that appeared "for the first time" between two snapshots used to be tucked into a collapsible section, hidden by default, on the theory they usually indicated false positives (a Full Disk Access grant, macOS reinitializing defaults). That guess was wrong too often — it obscured real changes and had no way to tell an actual first-time change from a setting whose "off" state just isn't recorded. Every recognized change now shows up directly.

- **Automatic cleanup of transient scheduled-snapshot noise** — Scheduled background snapshots occasionally caught macOS in the middle of some sort of reset, showing a batch of changes that flipped back on the next check. SetShot now detects these round-trips, removes the spurious in-between snapshot and its journal entries, and keeps any user-initiated change that landed in the same window.

## 1.0b23

- **macOS updates now appear as recognized changes** — When macOS is updated between two snapshots, the new version and build number appear as recognized changes in the comparison, so you can tell which update happened.

- **Software Updates setting** — A new Software Updates section in SetShot's Settings screen lets you toggle automatic update checking on or off at any time. Previously, this was only configurable at first launch.

- **Fixed: Automatic updates and "Check for Updates" not working** — The hourly update check interval was not reaching the app, so Sparkle was checking only once a day. Check for Updates also sometimes showed a progress spinner that never completed on macOS 26. Both are fixed. I hope.

- **Fixed: "Delete scheduled snapshots with no changes" preference reset on upgrade** — Users who had previously left that setting unchecked found it turned on after upgrading to 1.0b22. SetShot now detects and preserves your prior preference when upgrading.

- **Fixed: Sleep timer appeared as spurious recognized change** — On systems with many processes preventing sleep, a truncated `pmset` output line could make the sleep timer look like it changed on every scheduled snapshot. Fixed.

- **Knowledge base updates** — Suppressed duplicate Bluetooth trackpad gesture entries that were mirroring their built-in counterparts; added four-finger trackpad swipe gestures; added several power management settings (GPU switching, display dimming, standby delay, automatic restart after power failure, and more); improved App Icon Style labeling.

## 1.0b22

- **Redesigned snapshot list** — The snapshot library now uses a single list for all snapshots. Each row shows a brief summary of the recognized changes found since the previous snapshot, along with a count. Rows with no recognized changes say so explicitly — either "No recognized changes" or "X unrecognized change(s)" — so you can get a sense of what a comparison found.

- **New selection mechanics** — Click any snapshot to select it (shown with a checkmark). Click a second snapshot to form a Before/After pair — whichever is higher in the list is After, whichever is lower is Before. If you already have two selected and click a third, both are deselected and the new one gets the checkmark so you can build a fresh pair. Command-click to force-select a snapshot as Before, and Shift-click to force-select a snapshot as After.

- **Baseline snapshot improvements** — Built-in baseline snapshots are now labeled "macOS Sequoia 15.7.7 baseline defaults" (and similarly for Tahoe) for clarity, and appear in the same style as your own snapshots.

- **Auto-delete empty scheduled snapshots now defaults to on** — The setting to automatically remove scheduled snapshots with no changes was supposed to default to on, but was defaulting to off due to a missing preference value. Fixed.

- **Selectable text in Submit and Feedback sheets** — The setting summary in the Submit and Submit Feedback sheets can now be selected and copied.

- **Knowledge base updates** — Added energy settings (sleep timers, display sleep, Power Nap, standby delay, and more); added Allow Handoff; improved noise filtering for chronod and power management entries that were previously blanket-suppressed.

## 1.0b21

- **Smarter display of Finder new window setting** — Instead of showing cryptic codes like PfCm or PfLo, SetShot now shows your actual Mac name, home folder name, startup volume name, or the name of a custom folder you've chosen.
- **Current macOS alert sound names** — macOS 15 renamed most of the built-in alert sounds (Submarine → Submerge, Morse → Pong, Funk → Funky, etc.). SetShot now shows the current names rather than the legacy ones.
- **Journal search improvements** — Searching the journal now looks at setting values and your notes in addition to setting names and locations. The list also scrolls back to the top when you type a new search.
- **Fixed: Submit Feedback required at least one issue to be checked** — Typing in the notes field alone was enough to enable the Submit button, but clicking it would fail. Now the button stays disabled until you check at least one checkbox.
- **Fixed: Comparison from a notification could show incomplete results** — In some cases, clicking a SetShot notification to view a comparison would open the results before the knowledge base had finished loading, causing recognized changes to appear as unrecognized. This no longer happens.
- **Baseline improvement** — The built-in baseline snapshots were captured on a virtual machine and contained VM-specific computer names, which would appear as spurious "before" values in comparisons. These have been replaced with "not set."
- **Knowledge base updates** — Improved UI location labels throughout, correct Battery / Energy and Lock Screen paths for desktop Macs, and many new noise filters.

## 1.0b19

- **Check for Updates fix** — "Check for Updates" in the SetShot menu was incorrectly greyed out. Fixed.

## 1.0b18

- **Journal notes** — Click **Add note…** at the bottom of any journal entry to add a personal annotation. Notes save automatically when you click away and appear in HTML exports.
- **Journal HTML export** — Click **Export HTML…** next to **Clear All** to save your entire journal as a portable HTML file you can open in any browser.
- **Selectable text** — Text throughout the app can now be selected and copied.
- **About view search** — Use the search field in the About view to find specific help topics, with navigation between matches.
- **First-time changes** — Recognized settings that appear for the first time (with no value in the before snapshot) are shown in an expandable section in the comparison window, keeping the main results focused while still making first-time values accessible. The window automatically expands to make them easier to read.
- **Optional Data Sources** — Music App Settings and App Privacy Permissions capture are now opt-in. Enable them in **Settings → Optional Data Sources** when you want them; SetShot no longer requests these permissions automatically on first launch. Without them, SetShot merely captures fewer settings.
- **First snapshot change count** — The first snapshot no longer counts the number of changes from the baseline.
- **Desktop Mac improvements** — Battery-specific settings (sleep timers, charge limit, battery menu bar icon, etc.) no longer appear as recognized changes on desktop Macs without a battery.
- **More recognized settings** — Added Bluetooth Sharing (file receiving behavior, remote browsing permissions), Content Caching (cache size in GB, cache location, Share Internet Connection), Remote Login (Allow Full Disk Access for Remote Users), and Internet Sharing (source and target interfaces) to the knowledge base.

## 1.0b17

- **Knowledge base feedback** — Click **Submit Feedback** on any recognized change row to report issues with descriptions, System Settings paths, icons, or value formatting. Your feedback helps improve SetShot for everyone!
- **Journal management** — Use **Clear All** to delete the entire journal (with confirmation), or Control-click a section header to remove all entries from a single comparison.
- **Snapshot change counts** — Each snapshot in the library now shows how many recognized changes were found when compared to the previous snapshot.

## 1.0b16

- **Tahoe baseline** — Created a baseline snapshot to macOS 26.5.1 Taheo to replace the placeholder.
- **Recognized changes sorted by Settings pane** — Recognized changes in comparison results are now sorted in the same order as System Settings panes, making it easier to navigate to each one.
- **Knowledge base fixes** — Fixed a KB decode failure that prevented some entries from loading.

## 1.0b15

- **Icon fixes** — Restored missing icons for Screen Saver, Lock Screen, Sound, and Screenshot app after a regression in macOS 15.7.7.

## 1.0b14

- **Base snapshots** — SetShot now includes built-in baseline snapshots for macOS 15.7.7 Sequoia. Compare against a baseline to see how your current settings differ from a clean system.
- **Results HTML export** — Click **Export HTML…** in any comparison window to save the results as a portable HTML file.
- **Eliminated Command Line Tools dependency** — SetShot no longer requires Xcode Command Line Tools to be installed, and no longer triggers a developer tools install prompt.

## 1.0b13

- **USB audio device names** — USB audio devices (external DACs, audio interfaces, and similar hardware) now show their actual model name instead of a raw hardware identifier.
- **UI improvements** — Wider default window width, screenshot assets added to the About help guide, and a fix for a spinner animation that could stall during comparison.

## 1.0b12

- **Settings tab** — Moved the scheduler to a dedicated Settings tab so the main view stays focused on snapshots.
- **About view** — Added a built-in help guide covering all of SetShot's features. 
- **Submit All** — Click **Submit All** in any comparison window to review and send all unrecognized changes at once instead of one at a time.
- **Privacy section** — Added a privacy section to the About view explaining exactly what data SetShot sends and how it is handled.

## 1.0b11

- **macOS version-aware Settings paths** — The System Settings location shown for each recognized change now adapts to reflect the correct name for your macOS version.

## 1.0b10

- **Performance fix** — Capped unrecognized items at 500 and truncated very long values to prevent the comparison window from hanging when a snapshot contained an unusually large number of changes.

## 1.0b9

- **Apple-only domains** — SetShot now filters the settings scan to Apple-owned preference domains only, reducing noise from third-party apps that store settings in Apple-style preference files.

## 1.0b8

- **Voice Control** — Added recognition of the Voice Control enabled/disabled setting.
- **Noise filter improvements** — Suppressed additional macOS-internal values that change on their own without reflecting user-driven preference changes.

## 1.0b7

- **Access prompt fix** — Fixed an issue where the privacy database access prompt appeared on every launch instead of just the first time.

## 1.0b6

- **Crash fix** — Fixed a crash that occurred on launch when no snapshots had been taken yet.

## 1.0b5

- **Journal view** — Added a Journal tab that keeps a cumulative record of every recognized change found across all your comparisons, grouped by comparison date.
- **System Settings icons** — Comprehensive icon coverage for System Settings panes using SF Symbols and custom assets, so recognized changes show the correct pane icon.
- **Journal deduplication** — The journal now automatically removes duplicate entries, so running the same comparison twice doesn't create redundant records.
