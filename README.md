# ঢাকা ২০৯৯ — DHAKA 2099

তৃতীয়-পুরুষ (third-person) অ্যাকশন গেম। রাকিব নামের এক যোদ্ধা ধ্বংস হওয়া ঢাকায় ঢুকে
ডন আজগরের ঘাঁটিতে পৌঁছায়, তিনটি ক্লু সংগ্রহ করে, সন্ত্রাসীদের সাথে লড়াই করে এবং
বন্দী ইভাকে উদ্ধার করে।

A complete, playable third-person action game project for **Godot 4.3+**.
Everything is built from code: the ruined city, the characters, the weapons,
the sound effects and the interface. No paid assets, no plugins.

## স্ক্রিনশট / Screenshots

| মেনু | গেমপ্লে |
|---|---|
| ![menu](assets/screenshots/menu.png) | ![gameplay](assets/screenshots/gameplay.png) |

| ডন আজগর | হাসপাতাল ও পুলিশ SUV |
|---|---|
| ![boss](assets/screenshots/boss.png) | ![hospital](assets/screenshots/hospital.png) |

| ইভার খাঁচা |
|---|
| ![eva](assets/screenshots/eva.png) |

---

## ১. চালানো / Running it

1. [Godot 4.3+](https://godotengine.org/download) (Standard build, not .NET) ডাউনলোড করো।
2. Godot খুলে **Import** → এই ফোল্ডারের `project.godot` সিলেক্ট করো।
3. প্রথমবার খুললে Godot অ্যাসেট ইমপোর্ট করবে (কয়েক সেকেন্ড)।
4. **F5** চাপো।

> ফোনে বানাতে চাইলে: **Project → Export → Android**। এর জন্য Android export
> template এবং Android SDK লাগবে (Godot-এর ডকুমেন্টেশনে ধাপগুলো আছে)।
> পুরোনো ফোনে Vulkan সমস্যা করলে Project Settings → Rendering → Renderer থেকে
> `gl_compatibility` বেছে নাও (আলো/কুয়াশা কিছুটা সহজ হবে, খেলা চলবে)।

## ২. নিয়ন্ত্রণ / Controls

| কাজ | কীবোর্ড |
|---|---|
| চলা | `W A S D` |
| তাকানো | মাউস |
| গুলি | বাম ক্লিক (বা `J`) |
| এম / জুম | ডান ক্লিক চেপে ধরো |
| রিলোড | `R` |
| অস্ত্র বদল | `1`–`4` বা মাউস হুইল |
| লাফ | `Space` |
| দৌড় | `Shift` |
| ক্লু / ইভা | `E` |
| বিরতি | `Esc` |

মোবাইলে স্ক্রিনে জয়স্টিক ও বাটন স্বয়ংক্রিয়ভাবে আসবে (টাচস্ক্রিন ডিটেক্ট হলে)।

## ৩. মিশন / Mission

1. শহরের তিনটি এলাকা — **পুরাতন বাজার**, **ধ্বংস হাসপাতাল**, **রেডিও টাওয়ার** —
   থেকে ৩টি ক্লু সংগ্রহ করো (হলুদ আলোর স্তম্ভ দেখে চেনা যায়)।
2. তিনটি ক্লু পেলে ডনের ঘাঁটির অবস্থান (উত্তর প্রান্তের সিমেন্ট কম্পাউন্ড) আনলক হয়।
3. ঘাঁটির কাছে গেলে **ডন আজগর** (৭৮০ HP, ৩ ফেজ, গ্রেনেড, রিইনফোর্সমেন্ট) আক্রমণ করে।
4. ডন মরলে খাঁচার দরজা খোলে — ইভার কাছে গিয়ে `E` চাপো।
5. ভিক্টরি স্ক্রিনে সময়, কিল ও অ্যাকুরেসি দেখাবে।

টিপস: মাথায় গুলি করলে ২.৩× ক্ষতি, মৃত সন্ত্রাসীরা গোলা/স্বাস্থ্য/আর্মার ফেলে,
৭ সেকেন্ড গুলি না খেলে ধীরে ধীরে স্বাস্থ্য ফিরে।

## ৪. প্রজেক্টের গঠন / Structure

```
project.godot          # Godot 4.3 project config + autoloads
scenes/main.tscn       # one root node, game.gd drives everything
scripts/
  main.gd              # game flow: menu -> intro -> play -> pause/death/victory
  world_builder.gd     # 3D city grid: Dhaka PBR buildings, modular streets, vehicles, trees, skyline
  building_builder.gd  # realistic glass towers, concrete/brick apartments, market stalls, hospital
  pbr_materials.gd     # AmbientCG 1K CC0 PBR texture materials (facades, asphalt, concrete, brick)
  weapons.gd           # weapon stats (AR/SMG/Shotgun/Sniper) & normalized 3D gun models
  player.gd            # Rakib: over-the-shoulder camera, 4-weapon arsenal, 2-stage hitscan
  enemy.gd             # terrorist AI (patrol/alert/combat/search) + hit flash
  boss.gd              # Don Azgar: phases, ground-warned occluded grenades, reinforcements
  humanoid.gd          # rig-less low-poly character (fallback, animated in code)
  model_visual.gd      # Quaternius CC0 FBX characters + tactical gun-aiming bone pose
  character_factory.gd # picks FBX or Humanoid per character
  clue.gd / pickup.gd  # story clues, supply drops & 3D weapon crates
  hud.gd               # Free Fire-style HUD, weapon cards, hit/kill feed, settings, mobile controls
  radar.gd / compass_bar.gd / weapon_icon.gd / crosshair.gd / touch_button.gd / virtual_stick.gd / look_pad.gd
  audio.gd             # synthesised sound effects (guns, reload, headshot, explosion, ambient)
  globals.gd           # settings + Bengali/English strings
  ui.gd                # fonts, theme, widgets
assets/
  fonts/               # Noto Sans Bengali + Noto Sans (OFL)
  models/              # Quaternius CC0 characters, buildings, streets, vehicles, weapons, nature
tools/check.py         # small static sanity checker (optional)
```

## ৫. অ্যাসেট ও লাইসেন্স / Credits

- **ক্যারেক্টার, গাড়ি, রাস্তা ও অস্ত্র:** [Quaternius](https://quaternius.com) (CC0) — `assets/models/` (`assets/models/LICENSE-Quaternius.txt`)।
- **PBR ভবন, রাস্তা, ইট ও কংক্রিট টেক্সচার:** [AmbientCG](https://ambientcg.com) (CC0) — `assets/textures/` (`assets/textures/LICENSE-AmbientCG.txt`)।
- **ফন্ট:** Google Noto Sans Bengali ও Noto Sans — SIL Open Font License 1.1
  (`assets/fonts/LICENSE-Noto.txt`)।
- **বাকি সব** (শহর, অস্ত্র, ইফেক্ট, সাউন্ড, UI) কোডে তৈরি, কোনো বাইরের ফাইল ছাড়াই।

## ৬. টিউনিং / Tuning

- `scripts/globals.gd` → সব বাংলা/ইংরেজি টেক্সট, সংবেদনশীলতা, ভলিউম।
- `scripts/character_factory.gd` → কোন ক্যারেক্টার FBX ব্যবহার করবে
  (`USE_MODEL`)। মডেল অদ্ভুত দেখালে মেনুর **3D MODELS** বাটন বন্ধ করো —
  তখন কোডে-বানানো Humanoid ব্যবহার হবে।
- দ্রুত পরীক্ষার জন্য: `godot --path . -- --autostart` (ইন্ট্রো বাদ দিয়ে সরাসরি খেলা)।
- `scripts/world_builder.gd` → শহরের ঘনত্ব, আলো, কুয়াশা, এলাকার অবস্থান।
- `scripts/player.gd` / `enemy.gd` → গতি, ক্ষতি, নিখুঁততা।

## ৭. সীমাবদ্ধতা / Known limitations

- এটি একটি **স্টাইলাইজড লো-পলি** গেম, PUBG/Free Fire-এর ফটোরিয়ালিস্টিক গ্রাফিক্স নয়।
- ম্যাপ একটি (বড়) শহর, মাল্টিপ্লেয়ার নেই।
- অ্যানিমেশনসহ CC0 মডেল থাকলেও NPC-দের অস্ত্র ও অ্যানিমেশন লো-পলি স্টাইলের।
- FBX মডেলগুলোর অ্যানিমেশন নাম Godot-এ `Man_Idle`, `Man_Run` ইত্যাদি ধরে
  মেলানো হয়; না মিললে অটো-ফলব্যাক হিসেবে Humanoid ব্যবহৃত হয়।
- প্রথমবার প্রজেক্ট খোলার সময় Godot ১০–৩০ সেকেন্ড অ্যাসেট ইমপোর্ট করতে পারে।
