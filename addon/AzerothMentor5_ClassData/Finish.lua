-- Class data is loaded: put the global back, attach the Forever talent trees to each class, and make unknown fields plain nil.
-- 5.0.835: the spell list of a class is the live Forever spell book and nothing else. BOOK = every spell your trainer (or a quest) teaches, with the level of its first rank;
-- TALENT = the spells a talent gives, whose level follows from the row they sit in. A class text about a spell that is in neither list is dropped. Levels were read in Jan 2027
-- (public spell books of client 1.60.1, and for Warlock and Druid what the trainers showed in the game).
local ns = AzerothMentor5NS
local D = ns.ClassData
local T = rawget(D, "FOREVERTALENTS")
local B = rawget(D, "FOREVERBUILDS")
local BOOK = {
  DRUID = "Wrath=1,Healing Touch=1,Mark of the Wild=1,Moonfire=4,Rejuvenation=4,Thorns=6,Entangling Roots=8,Nature's Grasp=10,Bear Form=10,Growl=10,Maul=10,Demoralizing Roar=10,Teleport: Moonglade=10,Regrowth=12,Revive=12,Enrage=12,Cure Poison=14,Bash=14,Aquatic Form=16,Swipe=16,Faerie Fire=18,Hibernate=18,Cat Form=20,Claw=20,Rip=20,Shred=20,Prowl=20,Starfire=20,Rebirth=20,Omen of Clarity=20,Soothe Animal=22,Rake=24,Ferocious Bite=24,Remove Curse=24,Abolish Poison=26,Dash=26,Challenging Roar=28,Travel Form=30,Tranquility=30,Track Humanoids=32,Pounce=36,Frenzied Regeneration=36,Dire Bear Form=40,Hurricane=40,Innervate=40,Barkskin=44,Gift of the Wild=50",
  HUNTER = "Aspect of the Monkey=4,Aspect of the Hawk=10,Revive Pet=10,Mend Pet=12,Eyes of the Beast=14,Aspect of the Cheetah=20,Summon Hawk,Aspect of the Pack=40,Aspect of the Wild=46,Tranquilizing Shot=60,Auto Shot=1,Serpent Sting=4,Arcane Shot=6,Hunter's Mark=6,Concussive Shot=8,Distracting Shot=12,Multi-Shot=18,Scorpid Sting=22,Rapid Fire=26,Flare=32,Viper Sting=36,Volley=40,Raptor Strike=1,Track Beasts=1,Track Humanoids=10,Wing Clip=12,Immolation Trap=16,Mongoose Bite=16,Track Undead=18,Disengage=20,Freezing Trap=20,Track Hidden=24,Track Elementals=26,Frost Trap=28,Counterattack,Feign Death=30,Strider Kick,Track Demons=32,Explosive Trap=34,Track Giants=40,Track Dragonkin=50,Aimed Shot=20,Scare Beast=14,Eagle Eye=14,Tame Beast=10,Call Pet=10,Dismiss Pet=10,Feed Pet=10,Beast Lore=24,Aspect of the Beast=30",
  MAGE = "Arcane Intellect=1,Conjure Water=4,Conjure Food=6,Arcane Missiles=8,Polymorph=8,Dampen Magic=12,Slow Fall=12,Arcane Explosion=14,Amplify Magic=18,Remove Lesser Curse=18,Arcane Blast,Blink=20,Mana Shield=20,Counterspell=24,Arcane Wrath,Conjure Mana Agate=28,Mage Armor=34,Conjure Mana Jade=38,Conjure Mana Citrine=48,Arcane Brilliance=56,Conjure Mana Ruby=58,Fireball=1,Fire Blast=6,Flamestrike=16,Fire Ward=20,Pyroblast,Scorch=22,Blast Wave,Frostfire Bolt=40,Frost Armor=1,Frostbolt=4,Ice Block,Frost Nova=10,Blizzard=20,Ice Lance,Frost Ward=22,Cone of Cold=26,Ice Armor=30,Ice Barrier,Evocation=20,Shoot=1,Comprehend Scroll=6,Teleport: Stormwind=20,Teleport: Ironforge=20,Teleport: Orgrimmar=20,Teleport: Undercity=20,Teleport: Darnassus=30,Teleport: Thunder Bluff=30,Teleport: Dalaran=50,Portal: Stormwind=40,Portal: Ironforge=40,Portal: Orgrimmar=40,Portal: Undercity=40,Portal: Darnassus=50,Portal: Thunder Bluff=50",
  PALADIN = "Holy Light=1,Seal of Righteousness=1,Purify=8,Lay on Hands=10,Blessing of Wisdom=14,Consecration=20,Exorcism=20,Flash of Light=20,Seal of Light=30,Seal of Wisdom=38,Light's Vigil=40,Cleanse=42,Hammer of Wrath=44,Holy Wrath=50,Greater Blessing of Wisdom=54,Devotion Aura=1,Divine Protection=6,Hammer of Justice=8,Blessing of Protection=10,Righteous Fury=10,Seal of Fury=10,Blessing of Freedom=18,Blessing of Kings=20,Concentration Aura=22,Seal of Justice=22,Shadow Resistance Aura=28,Divine Intervention=30,Frost Resistance Aura=32,Divine Shield=34,Fire Resistance Aura=36,Hammer of the Righteous=40,Blessing of Sacrifice=46,Greater Blessing of Kings=60,Blessing of Might=4,Judgement=4,Holy Strike=6,Seal of the Crusader=6,Retribution Aura=16,Repentance,Greater Blessing of Might=52,Redemption=12,Sense Undead=20,Turn Undead=24,Summon Warhorse=40",
  PRIEST = "Smite=1,Lesser Heal=1,Power Word: Fortitude=1,Shadow Word: Pain=4,Power Word: Shield=6,Renew=8,Fade=8,Mind Blast=10,Resurrection=10,Inner Fire=12,Psychic Scream=14,Cure Disease=14,Heal=16,Dispel Magic=18,Fear Ward=20,Devouring Plague=20,Flash Heal=20,Holy Fire=20,Shackle Undead=20,Mind Soothe=20,Mind Vision=22,Mana Burn=24,Divine Spirit=30,Prayer of Healing=30,Mind Control=30,Shadow Protection=30,Abolish Disease=32,Levitate=34,Greater Heal=40,Lightwell=40,Divine Grace=10,Feedback=20,Desperate Prayer=10,Chastise=20,Starshards=10,Elune's Grace=20,Confounding Flash=10,Contingency Plan=20,Touch of Weakness=10,Dark Sacrifice=20,Hex of Weakness=10,Shadowguard=20,Shadow Word: Death=32,Shoot=1",
  ROGUE = "Eviscerate=1,Slice and Dice=10,Expose Armor=14,Garrote=14,Ambush=18,Rupture=20,Cheap Shot=26,Kidney Shot=30,Mutilate,Shank=24,Sinister Strike=1,Backstab=4,Gouge=6,Evasion=8,Sprint=10,Kick=12,Feint=16,Poised=18,Stealth=1,Pick Pocket=4,Sap=10,Distract=22,Vanish=22,Disarm Trap=30,Hemorrhage,Blind=34,Death Mark,Detect Traps=24,Safe Fall=40,Ghostly Strike,Pick Lock=16,Instant Poison=20,Crippling Poison=20,Mind-numbing Poison=24,Deadly Poison=30,Wound Poison=32",
  SHAMAN = "Lightning Bolt=1,Earth Shock=4,Earthbind Totem=6,Stoneclaw Totem=8,Flame Shock=10,Searing Totem=10,Fire Nova=12,Purge=12,Call of the Elements=20,Frost Shock=20,Totemic Recall=20,Magma Totem=26,Call of the Ancestors=30,Chain Lightning=32,Call of the Spirits=40,Stoneskin Totem=4,Lightning Shield=8,Strength of Earth Totem=10,Ghost Wolf=20,Totemic Call=22,Frost Resistance Totem=24,Fire Resistance Totem=28,Flametongue Totem=28,Grounding Totem=30,Nature Resistance Totem=30,Windfury Weapon=30,Windfury Totem=32,Sentry Totem=34,Windwall Totem=36,Grace of Air Totem=42,Healing Wave=1,Ancestral Spirit=12,Cure Poison=16,Tremor Totem=18,Healing Stream Totem=20,Lesser Healing Wave=20,Cure Disease=22,Poison Cleansing Totem=22,Mana Spring Totem=26,Reincarnation=30,Disease Cleansing Totem=38,Chain Heal=40,Riptide,Mana Tide Totem,Rockbiter Weapon=1,Flametongue Weapon=10,Frostbrand Weapon=20,Water Breathing=22,Far Sight=26,Water Walking=28,Astral Recall=30",
  WARLOCK = "Shadow Bolt=1,Immolate=1,Corruption=4,Bane of Agony=8,Drain Soul=10,Drain Life=14,Searing Pain=18,Rain of Fire=20,Drain Mana=24,Hellfire=30,Soul Fire=48,Death Coil=42,Curse of Weakness=4,Curse of Recklessness=14,Curse of Tongues=26,Curse of the Elements=20,Bane of Doom=60,Life Tap=6,Fear=8,Health Funnel=12,Howl of Terror=40,Shadow Ward=32,Banish=28,Subjugate Demon=30,Summon Imp=1,Summon Voidwalker=10,Summon Succubus=20,Summon Felhunter=30,Inferno=50,Ritual of Doom=60,Summon Felsteed=40,Create Healthstone=10,Create Soulstone=18,Create Firestone=28,Create Spellstone=36,Ritual of Summoning=20,Unending Breath=16,Eye of Kilrogg=22,Sense Demons=24,Shoot=1,Demon Skin=1,Demon Armor=20,Detect Invisibility=26",
  WARRIOR = "Battle Stance=1,Heroic Strike=1,Spearing Strike,Charge=4,Rend=4,Thunder Clap=6,Hamstring=8,Overpower=12,Tactical Mastery=14,Mocking Blow=16,Retaliation=20,Victory Rush=20,Mortal Strike,Battle Shout=1,Demoralizing Shout=14,Cleave=20,Slam=20,Intimidating Shout=22,Execute=24,Challenging Shout=26,Berserker Rage=30,Berserker Stance=30,Intercept=30,Whirlwind=36,Pummel=38,Bloodthirst,Recklessness=50,Bloodrage=10,Defensive Stance=10,Sunder Armor=10,Taunt=10,Shield Bash=12,Revenge=14,Shield Block=16,Disarm=18,Shield Wall=28,Shield Slam",
}
local TALENT = {
  DRUID = "Insect Swarm,Moonkin Form,Feral Charge,Lacerate,Primal Bite,Shifting Power,Swiftmend,Nature's Swiftness,Wild Growth",
  HUNTER = "Intimidation,Bestial Wrath,Trueshot Aura,Scatter Shot,Sniper Shot,Deterrence",
  MAGE = "Presence of Mind,Arcane Power,Combustion,Cold Snap",
  PALADIN = "Seal of Command,Holy Shock,Divine Favor,Holy Shield,Light's Vigil,Repentance,Oath of Light,Swift Judgement,Templar's Bulwark",
  PRIEST = "Inner Focus,Penance,Power Infusion,Holy Nova,Prayer of Mending,Mind Flay,Vampiric Embrace,Silence,Shadowform",
  ROGUE = "Cold Blood,Riposte,Blade Flurry,Adrenaline Rush,Premeditation,Preparation,Venom",
  SHAMAN = "Stormstrike,Lightning Mastery,Rage of the Farseer,Water Shield,Nature's Swiftness",
  WARLOCK = "Amplify Curse,Siphon Life,Curse of Exhaustion,Wrack,Fel Domination,Demonic Sacrifice,Soul Link,Shadowburn,Conflagrate,Bane of Havoc,Incinerate",
  WARRIOR = "Sweeping Strikes,Death Wish,Piercing Howl,Reckless Swings,Last Stand,Concussion Blow,Mortal Strike,Bloodthirst,Shield Slam",
}
local function book(token, def, trees)
  local have, row, out, done = {}, {}, {}, {}
  for _, a in ipairs(def.abilities or {}) do if not have[a.name] then have[a.name] = a end end
  for _, a in ipairs(def.forever and def.forever.abilities or {}) do if not have[a.name] then have[a.name] = a end end
  for _, tr in ipairs(trees or {}) do for _, e in ipairs(tr.t or {}) do row[e[2]] = e[1] end end
  local function add(name, lv)
    if done[name] then return end
    local a = have[name] or { group = "Spells", name = name }
    local r = row[name]; if not (lv or r) then return end
    a.level = lv or (10 + (r - 1) * 5); a.talent = (not lv) or nil
    done[name] = true; out[#out + 1] = a
  end
  for e in BOOK[token]:gmatch("[^,]+") do local n, l = e:match("^(.-)=(%d+)$"); add(n or e, tonumber(l)) end
  for n in TALENT[token]:gmatch("[^,]+") do add(n) end
  def.abilities = out
  local notes = def.forever and def.forever.talentNotes; if notes then for n in pairs(notes) do if not row[n] then notes[n] = nil end end end
  if def.forever then def.forever.abilities, def.forever.changes, def.forever.removed = nil, nil, nil end
end
for token, def in pairs(D.classes) do
  local trees = type(T) == "table" and T[token]
  if trees then def.forever = def.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }; def.forever.talents = trees; def.forever.builds = type(B) == "table" and B[token] or nil end
  if BOOK[token] then book(token, def, trees or nil) end
end
setmetatable(D, nil)
_G.AzerothMentor = ns.ClassKeep
ns.ClassKeep = nil
ns.Mark("Class/Data")
