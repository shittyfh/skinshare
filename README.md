# skinshare

a deadlock mod thing that lets your friends see the skins you downloaded for your character. enemies too if you're in a private match. and you see theirs.

hi this is my first time githubbin' so if something on here is set up weird that's why. if i did something wrong just open an issue and tell me

[![watch the tutorial](pics/video.png)](tutorial.mp4)

^ click that for the video. music by my cousin

---

## what does it do

normally when you put a skin mod on in deadlock you're the only one who sees it. skinshare fixes that

- you pick skins and voice lines for your heroes
- you get in a match with your friends
- anyone in your crew can see your skins on you
- you can see theirs on them

if you don't like what somebody has on you can change it. only you see the change, they still see their own thing

**everybody needs skinshare for this to work.** if nobody else in your match has it then nothing happens

---

## read this first

**this works for crews and private matches. it doesn't work on strangers in real matches.** deadlock only reads mods when it starts up. i tested it on the real game, putting skins in while it's running doesn't work and putting them in before it starts does

- **your crew:** their skins are there when the game opens. this is the good way
- **private matches:** if somebody's skin isn't there, quit deadlock, press **play** in skinshare and rejoin. or turn on **restart deadlock to load skins** in settings and it does that for you. whoever starts the match has to be you or somebody in your crew
- **real matches with strangers:** you can see what they're wearing in the **match** tab, but nothing of theirs gets downloaded. **don't quit to load it.** if you leave while people are connecting the match can get cancelled for everybody and you can get banned from matchmaking for a while

so this is early. stuff might break

---

## what you need

- windows, 64 bit
- deadlock on steam
- that's it

if you use [deadlock mod manager](https://github.com/deadlock-mod-manager/deadlock-mod-manager) or [grimoire](https://github.com/slush97/grimoire) then all your skins come over by themselves. you don't gotta do anything. if you don't have either one that's fine too

---

## tutorial

a baby could do this

### 1. download it

**[click here to download skinshare](../../raw/main/SkinShare.exe)**

it's one file. there's no installer and nothing to unzip. if your browser doesn't like it get the [zip](../../raw/main/skinshare.zip) instead, it's the same thing

### 2. open it

windows is probably gonna warn you about it. that's cuz it's not signed and signing costs money. all the code is on here so you can read it or build it yourself if you don't trust the exe. don't run stuff you don't trust

### 3. press play

![ready](pics/ready.png)

that's it. it finds deadlock and your mods by itself. if it can't find deadlock just open deadlock once from steam and leave skinshare open

when there's a new version it tells you. press **update** and it updates itself and opens again, you don't have to download anything. updates are signed with my key, so even if somebody hacked my github they couldn't push a fake one

leave skinshare open while you play. if you press x it goes down to the tray by the clock and keeps running

**SAFE Mode** stops 18+ mods and it's already on. **SUPERSAFE Mode** only allows popular mods, use that one if a kid is playing

---

## your skins

![skins](pics/skins.png)

go to the **skins** tab

- everything from mod manager or grimoire is already there, even the ones you have turned off
- turn skins on and off in mod manager or grimoire like normal, skinshare copies it
- want one that's not in there? go to gamebanana, copy the link, paste it in the box and press **add**
- voice lines work too
- hud, maps, menus and stuff you made yourself still work but only you see them

there's two checkboxes next to every skin

- **share** = other people see it on you
- **wear** = you see it on you

so you can have everybody else see one skin while you look at a different one

**shuffle** gives people a different skin of yours every match, if you have a few for the same hero

### using it with mod manager or grimoire

| | mod manager | grimoire |
|---|---|---|
| your mods come over by themselves | yes | yes |
| right color or version of a skin | yes | yes |
| press play in skinshare | yes | yes |
| press play in there instead | yes, if skinshare is open | put `-condebug` in your launch options first |
| vanilla button turns skinshare off too | yes | yes |
| get button sends you someone's skin | yes | yes |

easiest thing is always press play in skinshare. your normal mods still load

---

## test live loading

you don't need this. it checks if deadlock can load skins without a restart. it didn't work for me, but a game update could change that

1. press **play** and wait for the deadlock menu
2. in skinshare go to **settings**, press **test live loading**, then **start**
3. it'll tell you to go in the hero sandbox as a hero. go look if the skin is on and press yes or no
4. if it was on it'll tell you to leave and go back in. look if the skin is gone and press yes or no

if it works for you plz open an issue and tell me

---

## in a match

![match](pics/match.png)

go to the **match** tab and you'll see everyone in your match who has skinshare and what they're wearing

| button | what it does |
|---|---|
| checkbox | turn a person or one skin off |
| change | pick what that person looks like for you |
| never | never show that skin again, from anybody |
| block | never show that person's skins again |
| get | sends the skin to mod manager or grimoire so you can have it too |
| all default | turns everyone's skins off |

this is what **change** looks like. greg had xmas skins on, now greg is an alien. greg doesn't know

![change](pics/change.png)

if it has you as the wrong hero at the top, click the name and pick the right one

---

## playing with friends

go to the **crew** tab

1. one person presses **new**, then **invite**. that copies a code
2. send it to your friends
3. they copy the message, open the crew tab and press **join**

crew skins load when the game starts, so you don't have to restart in the middle of a match

**my heroes** is for if two of you have skins for the same hero. whoever claims the hero gets their skin loaded

don't post your code in public, anybody with it can join

---

## safety stuff

[![is skinshare safe](pics/safety.png)](safety.mp4)

^ there's a video for this too. it goes through every single thing

| | SUPERSAFE Mode | SAFE Mode | off |
|---|---|---|---|
| 18+ mods | no | no | yes |
| suggestive or violent mods | no | yes | yes |
| player names | hidden | filtered | mostly shown |
| strangers' mods need | 1,000 downloads, 14 days old | 100 downloads, 3 days old | 25 downloads, 1 day old |
| crew mods need | same as strangers | nothing | nothing |

SAFE Mode is what it starts on. these are for other people's skins, stuff you add yourself still works unless there's a pin on

no matter what you pick

- strangers can't send you files. everything comes from gamebanana and gets checked
- **it starts on ask first**, nobody's skins show up until you say ok. your crew counts as ok
- in real matches nothing from strangers gets downloaded at all
- it has to say **scanned and clean** on gamebanana or it's blocked. not scanned yet is blocked too
- every download gets checked against gamebanana's md5
- only `.vpk` files come out of the zip. links inside zips get ignored. if unpacking takes over 3 minutes or 2.5 gb it gets killed
- only models, textures, effects and sounds get through. no scripts, no ui, no code
- a skin can only change its own hero, files for other heroes get thrown out
- every file's header gets checked so broken files can't get in
- weird file paths get thrown out (`..`, windows device names, over 200 characters, over 8000 files)
- every sound gets played in the background first, both ears, up to 2 minutes. too loud and it's blocked
- if a hero model is way smaller than the real one it's blocked, cuz that's how you'd make someone invisible
- two people saying they're the same hero means nobody gets that skin
- if deadlock crashes right after loading your friends' skins it turns those off
- strangers can make you download 20 things an hour max, crew 100, 8 gb total
- when you're done playing, other people's skins get deleted. yours and your crew's stay
- hate and abuse stuff is blocked

you can put a **pin** on the settings so a kid can't change them

if something still gets through, press **never** and it's gone for good, then report it on gamebanana. and if you find a way around any of this tell me and i'll fix it

### virustotal

![virustotal](pics/virustotal.jpg)

2 out of 69 flagged it, microsoft (`Wacapew.C!ml`) and symantec (`ML.Attribute.HighConfidence`). both of those are machine learning, a computer guessing from what the exe looks like, not a virus they actually know. it's cuz it's new, not signed and updates itself. windows defender is microsoft so it might warn you

don't take my word for it. here's [the scan](https://www.virustotal.com/gui/file/9806d1e5a837685a3a63f7af6599da579bd15815c645c65bff8310e19861181c), and all the code is on here. if you're not sure about it don't run it

---

## settings

![settings](pics/settings.png)

| setting | what it does |
|---|---|
| name | what other people see |
| deadlock folder | it finds this by itself. if it doesn't, paste your deadlock folder and press set |
| show skins from | ask first (that's what it starts on), everyone, or just your crew |
| safety | the filters from up there |
| download limit | biggest mod it'll download |
| try loading skins without a restart | the live loading thing. it's off cuz it didn't work |
| restart deadlock to load skins | private matches only. closes and reopens the game for you, then you rejoin |
| load crew skins at launch | puts your crew's skins in before the game opens |
| delete other people's skins when you're done playing | on by default. when the match is over and deadlock closes, skins from people who aren't you or your crew get deleted |
| show my own skins | turn your own off without removing them |
| turn off skins for heroes changed by a game update | so a patch doesn't give you a broken hero |
| other players' voice lines | on or off |
| other players' effects | turn this off if flashing bothers you |
| keep running in tray when closed | x hides it and doesn't close it |
| start with windows | opens when your pc turns on |

### accessibility

![options](pics/options.png)

press **options** for bigger text, an easier to read font and high contrast. you can use the whole thing with a keyboard, tab or arrows to move, enter to press, esc to get out of a box

---

## something's broken

**it can't find deadlock**
open deadlock once from steam and leave skinshare open. if that doesn't work go to settings and paste your deadlock folder in. it's usually `c:\program files (x86)\steam\steamapps\common\deadlock`

**it says offline**
check your internet or your firewall. it keeps retrying by itself

**it says close deadlock, then press play here**
skinshare can't see your matches cuz deadlock got opened from somewhere else. do what it says

**nobody shows up in my match**
they probably don't have skinshare

**i see them but the skin isn't on them**
in a private match quit deadlock, press play in skinshare and rejoin. in a real match don't, just add them to your crew for next time

**it says late or next match**
the skin finished downloading after the hero already loaded. it'll be there next time

**it says outdated**
deadlock updated that hero and the skin might be broken now. press use if you want it anyway

**update doesn't work**
close deadlock first. if it says it can't update in that folder, move skinshare.exe somewhere else like your desktop

**it says crashed**
the game crashed with that skin on so it got turned off

**the game is messed up**
close deadlock, settings, **remove from game**. then verify the game files in steam

**something else**
go to the **log** tab, press **copy**, and paste it in an issue on here. take out anything you don't want people to see first

---

## questions

**can i get banned**
it doesn't inject anything or mess with the game's memory. it just puts skin files in the game's folder and changes one text file so the game reads them, like other mods do. i don't know of anybody getting banned for skins but i can't promise anything, so use it at your own risk

**does it give me an advantage**
no, it's skins and sounds

**do they see my skin if they don't have skinshare**
no

**what do other people see about me**
your skinshare name and the skins you're sharing go to people in your match and your crew. that's it

**where does it go through**
two free public message servers, emqx and hivemq. match and crew messages are encrypted. it also checks this page for updates when it opens. the servers can still see your ip like any website can

**does it cost money**
no

**why is this an app and not a regular mod**
deadlock mods can't run code or go on the internet, so something outside the game has to do it

---

## how to remove it

1. close deadlock
2. in skinshare, turn off **start with windows** if you had it on
3. settings, **remove from game**
4. press **quit**
5. delete skinshare.exe. delete `%appdata%\skinshare` too if you want your settings gone

it saves a copy of the one game file it changes, it's called `gameinfo.gi.skinshare.bak`

---

## for nerds

it's open source, [mit license](LICENSE). that means you can use the code, change it and put out your own version, just keep the license file with it. [licenses.txt](licenses.txt) has the ones for the stuff inside it. the mods and skins belong to whoever made them

it's lua running on luajit. there's one small c file in `engine` that opens the window and draws stuff, and it all gets packed into one exe

to build it you need mingw-w64 and python. put [luajit](https://github.com/luajit/luajit) and [minimp3](https://github.com/lieff/minimp3) in the `engine` folder, build luajit for windows as a static library, then run `engine/build.sh` with the `src` folder and where you want the exe

<details>
<summary>the security stuff</summary>

- rooms come from the lobby id or crew code through pbkdf2-sha256, 200,000 rounds, so guessing a lobby id takes forever
- messages are encrypted (sha-256 stream + hmac) and signed with ecdsa p-256. replays get dropped by timestamp, max 60 messages a second, 11 people per match room
- two people with the same name get their id shown so nobody can pretend to be your friend
- updates are signed with ecdsa p-256 and checked with sha-256 twice. older versions get rejected
- it only loads dlls from system32, so a fake dll next to the exe does nothing. remote and low integrity dlls are blocked too
- built with aslr, dep and stack protection
- the mp3 decoder got hit with about 2 million broken files under addresssanitizer with zero memory errors
- it never touches the game's memory and never changes the game's exe. the only file of the game it edits is the searchpaths part of gameinfo.gi, and it keeps a backup

</details>

<details>
<summary>how it actually works</summary>

- it reads deadlock's console log to see when you get a match and who you're playing
- the lobby id turns into a secret room, so only people in your match end up in it
- everybody in the room says what skins they have. just gamebanana ids, no files
- messages are encrypted and signed so people can't pretend to be you
- your skinshare downloads the files from gamebanana, checks them and puts them in `citadel/skinshare`
- crew skins get packed into a vpk before launch
- it adds a few lines to `gameinfo.gi` so the game reads that folder. works next to mod manager and grimoire

</details>

---

## credits

made by dizay

music by my cousin

photos in the videos are from the ubuntu photo contest

mods in the videos and pictures are by sodaspheal, seaotterdawn, spareyote, aaa0, plariou and marcoosh on gamebanana. go download their stuff

not made by valve
