-- What players of each class do their damage with, shipped as a starting point (tools/gen_classseed.lua). Generated; do not edit. No names are kept.
-- { lv = level, n = fights, done = damage, sp = { spell = damage } }
local ns = AzerothMentor5NS.L4
ns.ClassSeed = {
  DRUID = {
    {lv=14,n=60,done=9423,sp={["Wrath"]=4460,["Moonfire"]=3304,["Maul"]=1659}},
  },
  HUNTER = {
    {lv=17,n=130,done=10046,sp={["Arcane Shot"]=6222,["Serpent Sting"]=3059,["Raptor Strike"]=765}},
  },
  WARLOCK = {
    {lv=39,n=700,done=702217,sp={["Corruption"]=211844,["Rain of Fire"]=138930,["Bane of Agony"]=135085,["Immolate"]=106859,["Hellfire"]=51112,["Shadow Bolt"]=37158,["Searing Pain"]=7417,["Drain Soul"]=4750,["Siphon Life"]=4072,["Drain Life"]=3182}},
  },
}
