import asyncio
import ctypes
import json
import os
import queue
import random
import sys
import threading
import time
from ctypes import wintypes

HERE = os.path.dirname(os.path.abspath(__file__))
GIFTS_FILE = os.path.join(HERE, "gifts.json")
USER_FILE = os.path.join(HERE, "my_username.txt")

EFFECT_KEYS = {
    "mysterynade": "F5",
    "randomgun": "F6",
    "flash": "F7",
    "heal": "F9",
    "airstrike": "F10",
    "onehp": "F11",
    "zoomies": "F12",
    "godmode": "F2",
    "nuke": "F4",
    "hunted": "Insert",
    "blindenemies": "Home",
    "smokeparty": "End",
    "teleport": "Pageup",
    "disco": "Pagedown",
    "launch": "Pause",
    "noreload": "ScrollLock",
}

VK = {
    "F2": (0x71, False), "F4": (0x73, False), "F5": (0x74, False), "F6": (0x75, False),
    "F7": (0x76, False), "F9": (0x78, False), "F10": (0x79, False), "F11": (0x7A, False),
    "F12": (0x7B, False), "Insert": (0x2D, True), "Home": (0x24, True), "End": (0x23, True),
    "Pageup": (0x21, True), "Pagedown": (0x22, True), "Pause": (0x13, False),
    "ScrollLock": (0x91, False),
}

DEFAULT_GIFTS = {
    "gap_seconds": 1.2,
    "max_repeats": 10,
    "gifts": {
        "Rose": "flash",
        "TikTok": "mysterynade",
        "Finger Heart": "heal",
        "Doughnut": "randomgun",
        "Confetti": "airstrike",
    },
    "coin_tiers": [
        {"min_coins": 1000, "effect": "godmode"},
        {"min_coins": 500, "effect": "nuke"},
        {"min_coins": 199, "effect": "hunted"},
        {"min_coins": 99, "effect": "airstrike"},
        {"min_coins": 30, "effect": "randomgun"},
        {"min_coins": 10, "effect": "blindenemies"},
        {"min_coins": 1, "effect": "random"},
    ],
    "random": ["flash", "mysterynade", "disco", "launch", "smokeparty", "zoomies"],
}

user32 = ctypes.WinDLL("user32", use_last_error=True) if os.name == "nt" else None

INPUT_KEYBOARD = 1
KEYEVENTF_EXTENDEDKEY = 0x1
KEYEVENTF_KEYUP = 0x2


class MOUSEINPUT(ctypes.Structure):
    _fields_ = [("dx", wintypes.LONG), ("dy", wintypes.LONG), ("mouseData", wintypes.DWORD),
                ("dwFlags", wintypes.DWORD), ("time", wintypes.DWORD), ("dwExtraInfo", ctypes.c_size_t)]


class KEYBDINPUT(ctypes.Structure):
    _fields_ = [("wVk", wintypes.WORD), ("wScan", wintypes.WORD), ("dwFlags", wintypes.DWORD),
                ("time", wintypes.DWORD), ("dwExtraInfo", ctypes.c_size_t)]


class HARDWAREINPUT(ctypes.Structure):
    _fields_ = [("uMsg", wintypes.DWORD), ("wParamL", wintypes.WORD), ("wParamH", wintypes.WORD)]


class _INPUTUNION(ctypes.Union):
    _fields_ = [("mi", MOUSEINPUT), ("ki", KEYBDINPUT), ("hi", HARDWAREINPUT)]


class INPUT(ctypes.Structure):
    _fields_ = [("type", wintypes.DWORD), ("u", _INPUTUNION)]


def send_key(name):
    vk, extended = VK[name]
    scan = user32.MapVirtualKeyW(vk, 0) if user32 else 0
    flags = KEYEVENTF_EXTENDEDKEY if extended else 0
    for up in (False, True):
        inp = INPUT()
        inp.type = INPUT_KEYBOARD
        inp.u.ki = KEYBDINPUT(vk, scan, flags | (KEYEVENTF_KEYUP if up else 0), 0, 0)
        if user32:
            user32.SendInput(1, ctypes.byref(inp), ctypes.sizeof(INPUT))
        time.sleep(0.05)


def load_gifts():
    if not os.path.exists(GIFTS_FILE):
        with open(GIFTS_FILE, "w", encoding="utf-8") as f:
            json.dump(DEFAULT_GIFTS, f, indent=2)
    with open(GIFTS_FILE, encoding="utf-8") as f:
        data = json.load(f)
    for key, value in DEFAULT_GIFTS.items():
        data.setdefault(key, value)
    data["gifts_lower"] = {k.lower(): v for k, v in data["gifts"].items()}
    data["coin_tiers"] = sorted(data["coin_tiers"], key=lambda t: t["min_coins"], reverse=True)
    return data


def get_username():
    name = ""
    if os.path.exists(USER_FILE):
        with open(USER_FILE, encoding="utf-8") as f:
            name = f.read().strip()
    if not name:
        name = input("Your TikTok username (without @): ").strip().lstrip("@")
        with open(USER_FILE, "w", encoding="utf-8") as f:
            f.write(name)
    return name


CFG = load_gifts()
JOBS = queue.Queue()
KEYS_ON = True

KNOWN_COINS = {
    "rose": 1, "tiktok": 1, "gg": 1, "ice cream cone": 1, "finger heart": 5,
    "perfume": 20, "doughnut": 30, "hand hearts": 100, "confetti": 100,
    "sunglasses": 199, "corgi": 299, "money gun": 500, "galaxy": 1000,
    "whale diving": 2150, "lion": 29999, "universe": 44999,
}


def pick_effect(gift_name, coins):
    effect = CFG["gifts_lower"].get(gift_name.lower())
    if not effect:
        for tier in CFG["coin_tiers"]:
            if coins >= tier["min_coins"]:
                effect = tier["effect"]
                break
    if effect == "random":
        effect = random.choice(CFG["random"])
    return effect


def queue_effect(effect, who, why):
    if effect not in EFFECT_KEYS:
        print(f"  !! '{effect}' isn't an effect. Options: {', '.join(EFFECT_KEYS)}")
        return
    JOBS.put((effect, who, why))


def worker():
    while True:
        effect, who, why = JOBS.get()
        key = EFFECT_KEYS[effect]
        stamp = time.strftime("%H:%M:%S")
        if KEYS_ON:
            print(f"[{stamp}] {why} from {who} -> {effect.upper()} ({key})")
            send_key(key)
        else:
            print(f"[{stamp}] {why} from {who} -> would do {effect.upper()} ({key}) [keys off]")
        time.sleep(float(CFG["gap_seconds"]))


def attr(obj, *names, default=None):
    for name in names:
        if obj is not None and hasattr(obj, name):
            value = getattr(obj, name)
            if value is not None:
                return value
    return default


def handle_gift(name, coins, count, who):
    times = max(1, min(count, int(CFG["max_repeats"])))
    for _ in range(times):
        effect = pick_effect(name, coins)
        if effect:
            queue_effect(effect, who, f"{name} x{count} ({coins} coins)" if count > 1 else f"{name} ({coins} coins)")


def fake_gift(args):
    count = 1
    if len(args) > 1 and args[-1].lower().startswith("x") and args[-1][1:].isdigit():
        count = int(args[-1][1:])
        args = args[:-1]
    coins = None
    if len(args) > 1 and args[-1].isdigit():
        coins = int(args[-1])
        args = args[:-1]
    name = " ".join(args)
    if coins is None:
        coins = KNOWN_COINS.get(name.lower(), 1)
    handle_gift(name, coins, count, "fake_viewer")


DEMO = [
    ("Rose", 1, 1), ("Finger Heart", 5, 1), ("TikTok", 1, 3), ("Doughnut", 30, 1),
    ("Perfume", 20, 1), ("Confetti", 100, 1), ("Sunglasses", 199, 1), ("Ice Cream Cone", 1, 2),
]


def demo():
    print("  Demo: a fake gift every 4 seconds, starting in 5. Click into Siege now.")
    time.sleep(5)
    for name, coins, count in DEMO:
        handle_gift(name, coins, count, "demo_viewer")
        time.sleep(4)
    print("  Demo done. (Nuke and God mode are left out; try 'gift Money Gun' or 'gift Galaxy'.)")


HELP = """Commands:
  gift Rose            pretend someone sent a Rose
  gift Galaxy          pretend someone sent a Galaxy (1000 coins, God mode)
  gift Perfume 20 x5   any gift name, coins, and a streak of 5
  demo                 a run of fake gifts, one every 4 seconds
  nuke / godmode / ... fire one effect directly ('list' shows them all)
  keys off / keys on   stop or start actually pressing keys
  reload               re-read gifts.json after you edit it
Fake gifts and effects fire 3 seconds after you press Enter, so click into Siege.
"""


def console():
    print(HELP)
    global CFG, KEYS_ON
    for line in sys.stdin:
        parts = line.strip().split()
        if not parts:
            continue
        cmd = parts[0].lower()
        if cmd == "list":
            print("  " + ", ".join(EFFECT_KEYS))
        elif cmd == "help":
            print(HELP)
        elif cmd == "reload":
            CFG = load_gifts()
            print("  gifts.json reloaded")
        elif cmd == "keys" and len(parts) > 1:
            KEYS_ON = parts[1].lower() == "on"
            print("  keys " + ("ON: effects will fire in the game" if KEYS_ON else "OFF: just showing what would happen"))
        elif cmd == "demo":
            threading.Thread(target=demo, daemon=True).start()
        elif cmd == "gift" and len(parts) > 1:
            print("  sending in 3...")
            time.sleep(3)
            fake_gift(parts[1:])
        elif cmd in EFFECT_KEYS:
            print(f"  {cmd} in 3...")
            time.sleep(3)
            queue_effect(cmd, "you", "Test")
        else:
            print("  unknown. Type 'help'.")


def run_live(username):
    from TikTokLive import TikTokLiveClient
    from TikTokLive.events import ConnectEvent, DisconnectEvent, GiftEvent

    client = TikTokLiveClient(unique_id="@" + username)

    @client.on(ConnectEvent)
    async def on_connect(event):
        print(f"Connected to @{username}'s live. Gifts will show up here.\n")

    @client.on(DisconnectEvent)
    async def on_disconnect(event):
        print("Disconnected from TikTok.")

    @client.on(GiftEvent)
    async def on_gift(event):
        gift = attr(event, "gift")
        streakable = bool(attr(gift, "streakable", default=False))
        if streakable and bool(attr(event, "streaking", default=False)):
            return
        name = str(attr(gift, "name", default="?"))
        coins = int(attr(gift, "diamond_count", "diamondCount", default=0) or 0)
        count = int(attr(event, "repeat_count", "repeatCount", default=1) or 1)
        user = attr(event, "user")
        who = attr(user, "unique_id", "uniqueId", "nickname", default="someone")
        handle_gift(name, coins, count, who)

    client.run()


def main():
    print("=" * 60)
    print(" TikTok Chaos bridge")
    print("=" * 60)
    print("Keep Siege as the focused window while you're live:")
    print("key presses go to whatever window is in front.\n")
    threading.Thread(target=worker, daemon=True).start()
    global KEYS_ON

    print("  [1] Practice: fake gifts, no TikTok needed")
    print("  [2] Preview: watch someone else's live (keys off, just shows what would happen)")
    print("  [3] Go live: connect to my live")
    choice = "1" if "--test" in sys.argv else input("Choose 1-3: ").strip()
    print()

    if choice == "1":
        print("Practice mode.\n")
        threading.Thread(target=console, daemon=True).start()
        while True:
            time.sleep(1)

    if choice == "2":
        username = input("Username of someone who's live right now (without @): ").strip().lstrip("@")
        KEYS_ON = False
        print("Preview mode: keys are OFF. Type 'keys on' if you want their gifts to hit your game.\n")
    else:
        username = get_username()
    threading.Thread(target=console, daemon=True).start()
    while True:
        try:
            print(f"Connecting to @{username}...")
            run_live(username)
            print("Live ended or dropped. Reconnecting in 10 seconds...")
            time.sleep(10)
        except KeyboardInterrupt:
            return
        except Exception as e:
            kind = type(e).__name__
            if "Offline" in kind:
                print("You're not live yet. Trying again in 30 seconds...")
            else:
                print(f"Connection problem ({kind}: {e}). Trying again in 30 seconds...")
            time.sleep(30)


if __name__ == "__main__":
    main()
