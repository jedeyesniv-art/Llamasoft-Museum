// catalogue.cpp - the games' dates, machines and series (catalogue.h). Sources checked 2026-12-14; NOTES.md "The
// catalogue" lists them and the dates still in doubt.
#include "catalogue.h"

#include <algorithm>
#include <cstdio>

namespace catalogue {
namespace {

using M = Machine;

// Sources (short names; NOTES.md "The catalogue" has the full ones)
constexpr const char* kWp = "Wikipedia, Jeff Minter: Games";
constexpr const char* kIos = "gingerbeardman.com: App Store dates";
constexpr const char* kSteam = "Steam store";
constexpr const char* kOld = "the launcher's earlier year (unchecked)";

std::vector<Entry> MakeTable() {
  // In release order: by year, then by date where known, then by hand (an order of release within the year that no
  // source contradicts).
  std::vector<Entry> t = {
      // 1982 .. 1987: within each year in the order of "Llamasoft: The Jeff Minter Story" (Digital Eclipse, with Jeff:
      // its playable games as IGN lists them; owner 2026-12-14). Traxx isn't in it: by its show, before Gridrunner.
      // 1981 - VIC-20 (Retro Gamer 12's coverdisc = Llamasoft's 1996 set; owner 2026-12-14)
      {"deflex_v", {{M::Vic20, "VIC-20", {1981}, "its own text: (C) JEFF MINTER 1981"}}, 0, "THE FIRST DEFLEX"},
      // 1982 - VIC-20
      // (3D Labyrinth: The Jeff Minter Story lists "3D" first of all, before Deflex [1981]; Wikipedia 1982)
      {"3d_labyrinth", {{M::Vic20, "VIC-20", {1982}, "Wikipedia, List of maze video games"}}},
      {"ratman", {{M::Vic20, "VIC-20", {1982}, "its own title: (C) JEFF MINTER 1982"}}},
      // (ZX Spectrum, Jeff's own: its title "(C) JEFF MINTER 1982"; spectrumcomputing.co.uk entry 5063, Llamasoft 48K;
      // The Jeff Minter Story's order: Rat Man, Superdeflex, Bomber. Added 2026-12-15, owner)
      {"super_deflex", {{M::Spectrum, "ZX SPECTRUM", {1982}, "its own title: (C) JEFF MINTER 1982"}}, 0,
       "SID THE SILLY SPACE INVADER"},
      // (The Jeff Minter Story's "Bomber" - after Rat Man and Superdeflex; first Bomb Buenos Aires, renamed
      // Blitzkrieg, City Bomb on the Spectrum: spectrumcomputing.co.uk entry 972. Added 2026-12-15, owner)
      {"blitzkrieg", {{M::Vic20, "VIC-20", {1982}, "its tape: (C) JEFF MINTER 1982"}}, 0, "ONCE BOMB BUENOS AIRES"},
      // (Wikipedia: Rox III 1982; the launcher had 1983)
      // (one tile with Rox 64, owner 2026-12-15; Rox 64: gamescrobbler.com, Llamasoft 1983)
      {"rox_iii", {{M::Vic20, "VIC-20", {1982}, kWp}, {M::C64, "C64", {1983}, "gamescrobbler.com (Llamasoft 1983)"}},
       0, "ROX III - ROX 64"},
      {"abductor", {{M::Vic20, "VIC-20", {1982}, "Wikipedia; eHive (Llamasoft 1982)"}}},
      // (Jeff Minter's 1997 notes: shown at the PCW show, September 1982; its inlay is dated 1982 - Wikipedia has 1983)
      {"traxx", {{M::Vic20, "VIC-20", {1982}, "its inlay, 1982; Jeff Minter: the PCW show, September 1982"}}},
      // (the Gridrunner Collection's, folded in 2026-12-14; the VIC-20 cartridge says "(C) 1982 H.E.S.")
      {"gridrunner", {{M::Vic20, "VIC-20", {1982}, kWp}, {M::C64, "C64", {1983}, kWp},
                      {M::Atari8, "ATARI 8-BIT", {1983}, kWp}}, kGridrunner},
      // (with Defenda, its earlier form - the same code to 98%, its own title "by Jeff Minter": one tile, owner
      // 2026-12-15)
      {"andes_attack", {{M::Vic20, "VIC-20", {1982}, kWp}}, kDefender, "AND DEFENDA, ITS EARLIER FORM"},
      // 1983
      // (ZX Spectrum, Jeff's own: spectrumcomputing.co.uk entry 2263, Llamasoft 1983, 48K; reviewed in Crash 1,
      // February 1984. Added 2026-12-15, owner)
      {"headbangers_heaven", {{M::Spectrum, "ZX SPECTRUM", {1983}, "spectrumcomputing.co.uk (Llamasoft 1983)"}}, 0,
       "A GAME FOR THE HEAVY METAL FIEND"},
      {"amc", {{M::C64, "C64", {1983}, kWp}, {M::Atari8, "ATARI 8-BIT", {1983}, kWp}}, kCamels | kDefender},
      {"laser_zone", {{M::Vic20, "VIC-20", {1983}, kWp}, {M::C64, "C64", {1983}, kWp}}},
      // (the C16 one: Aaron Liddiment's conversion, 1986)
      {"matrix", {{M::Vic20, "VIC-20", {1983}, kWp}, {M::C64, "C64", {1983}, kWp},
                  {M::C16, "C16 - PLUS/4", {1986}, "Aaron Liddiment's conversion (the Gridrunner Collection's notes)"}},
       kGridrunner, "GRIDRUNNER 2"},
      // (Wikipedia: C64 1983, Atari 8-bit 1984; the launcher had 1984 for both)
      {"hover_bovver", {{M::C64, "C64", {1983}, kWp}, {M::Atari8, "ATARI 8-BIT", {1984}, "Wikipedia, Hover Bovver"}},
       kHoverBovver},
      {"metagalactic_llamas", {{M::Vic20, "VIC-20", {1983}, kWp}, {M::C64, "C64", {1984}, kWp}}, 0,
       "BATTLE AT THE EDGE OF TIME"},
      // 1984
      {"rmc", {{M::C64, "C64", {1984}, kWp}}, kCamels},
      {"hellgate", {{M::Vic20, "VIC-20", {1984}, kWp}, {M::C64, "C64", {1984}, kWp}}},
      {"sheep_in_space", {{M::C64, "C64", {1984}, "Wikipedia (New Scientist review, December 1984)"}}, kDefender},
      {"ancipital", {{M::C64, "C64", {1984}, kWp}}},
      // The Lightsynth Collection's light synths (folded in 2026-12-14), each in its year; Psychedelia and Colourspace
      // where The Jeff Minter Story's list has them.
      {"psychedelia", {{M::C64, "C64", {1984}, "Wikipedia, Jeff Minter; the Lightsynth Collection"}}, kLightSynth,
       "LIGHT SYNTHESIZER"},
      // 1985 .. 1987
      // Jeff's demos (Llamasoft's 1996 set; owner 2026-12-14). Dates from their own text: Syncro (Batalyx's game, 1985;
      // its demo "Syncro 9"), Taurus / Torus ("from Iridis": 1986). The Syncros open 1985 (owner: before Batalyx -
      // its previews); the Torus demos follow Iridis Alpha.
      {"syncro", {{M::C64, "C64", {1985}, "its own text: Batalyx's Syncro (Batalyx 1985, Wikipedia)"}}, 0, "DEMO"},
      {"syncro_ii", {{M::C64, "C64", {1985}, "its own text: Batalyx's Syncro II (Batalyx 1985, Wikipedia)"}}, 0, "DEMO"},
      {"mama_llama", {{M::C64, "C64", {1985}, kWp}}},
      {"colourspace", {{M::Atari8, "ATARI 800", {1985}, "Wikipedia, Jeff Minter; the Lightsynth Collection"}}, kLightSynth,
       "LIGHT SYNTHESIZER"},
      {"batalyx", {{M::C64, "C64", {1985}, kWp}}},
      {"iridis_alpha", {{M::C64, "C64", {1986}, kWp}}},
      // (Torus Two on the same tile, owner 2026-12-15: its own text "after Taurus / Torus", 1986)
      {"torus", {{M::C64, "C64", {1986}, "its own text: a fractal sound demo from Iridis Alpha (1986)"}}, kLightSynth,
       "DEMOS ONE AND TWO"},
      {"colourspace_st", {{M::AtariST, "ATARI ST", {1986}, "its readme: one of the first ST products, 1986"}},
       kLightSynth, "LIGHT SYNTHESIZER"},
      {"romc", {{M::C64, "C64", {1987}, kWp}}, kCamels, "MUTANT CAMELS 2"},
      {"voidrunner", {{M::C16, "C16", {1987}, kWp}, {M::C64, "C64", {1987}, kWp}}, kGridrunner},
      // Atari ST / Falcon / Jaguar
      {"andes_attack_st", {{M::AtariST, "ATARI ST", {1988}, kOld}}, kDefender},
      {"trip_a_tron", {{M::AtariST, "ATARI ST", {1988}, "Wikipedia, Trip-a-Tron"}}, kLightSynth,
       "LIGHT SYNTHESIZER"},
      // (Wikipedia: Amiga 1989, ST 1991; the launcher had ST 1989 and there is a boxed ST release - to check)
      {"super_gridrunner", {{M::AtariST, "ATARI ST", {1989}, kOld}, {M::Amiga, "AMIGA", {1989}, kWp}}, kGridrunner},
      {"defender_2", {{M::AtariST, "ATARI ST", {1990}, kWp}}, kDefender},
      {"photon_storm", {{M::AtariST, "ATARI ST", {1990}, kWp}}},
      {"llamatron", {{M::AtariST, "ATARI ST", {1991}, "Wikipedia, Llamatron"}}, kRobotron},
      // (Wikipedia's Revenge article: 1992)
      {"rmc_st", {{M::AtariST, "ATARI STE - TT", {1991}, kWp}}, kCamels},
      {"hardcore", {{M::AtariST, "ATARI ST", {1992}, "its title screen: YAK 1992; Wikipedia"}}, 0, "UNFINISHED"},
      // (Wikipedia: 1995)
      {"llamazap", {{M::Falcon, "ATARI FALCON030", {1993}, "Atarimania"}}, kDefender | kAtari},
      // The Tempest Collection (folded in 2026-12-14): Tempest 2000 on the Jaguar, Tempest 3000 on the Nuon, TxK on the
      // PS Vita (+ its 2015 PC beta)
      {"t2k", {{M::Jaguar, "ATARI JAGUAR", {1994}, "Wikipedia, Tempest 2000"}}, kTempest | kAtari},
      {"vlm", {{M::Jaguar, "ATARI JAGUAR CD", {1995}, "Wikipedia, Atari Jaguar CD (1995)"}}, kLightSynth | kAtari,
       "VIRTUAL LIGHT MACHINE"},
      {"defender_2000", {{M::Jaguar, "ATARI JAGUAR", {1996, 2, 14}, "Wikipedia, Defender 2000 (North America)"}},
       kDefender | kAtari},
      // VLM-2: inside Nuon DVD players (VM Labs, 2000)
      {"t3k", {{M::Nuon, "NUON DVD PLAYERS", {2000}, "Wikipedia, Tempest 3000"}}, kTempest},
      {"vlm2", {{M::Nuon, "NUON DVD PLAYERS", {2000}, "Wikipedia, Nuon (2000); the Lightsynth Collection"}}, kLightSynth,
       "VIRTUAL LIGHT MACHINE 2"},
      // PC. Deflex and Hover Bovver 2 were Pocket PC games first, with PC versions the same year (Wikipedia; Sockmonsters
      // "Clearly Minter": Pocket PC 2002); their PC programs were built in April 2002. No earlier date found (the Pocket
      // PC itself came out in 2000). Gridrunner++: the same framework, finished for the PC only - too slow on the
      // Pocket PC (Jeff's history of Gridrunner, minotaurproject.co.uk).
      {"deflex", {{M::PC, "PC", {2002}, "Pocket PC + PC 2002 (Wikipedia; deflex.exe built 2002-04-21)"}}, kDeflex},
      {"hover_bovver_2", {{M::PC, "PC", {2002}, "Pocket PC + PC 2002 (Wikipedia; HoverBovver.exe built 2002-04-22)"}},
       kHoverBovver, "GRAND THEFT FLYMO"},
      {"grpp", {{M::PC, "PC", {2002}, kWp}}, kGridrunner, "ENHANCED EDITION BY FROGACUDA"},
      // Neon: the Xbox 360 dashboard's light synth - the console's North American launch
      {"neon", {{M::Xbox360, "XBOX 360 DASHBOARD", {2005, 11, 22}, "Wikipedia, Xbox 360 (launch)"}}, kLightSynth},
      {"sg", {{M::PC, "PC", {2008}, "Wikipedia (Steam: 2009-03-19)"}}, kTempest, "", {2007}, "XBOX 360"},
      {"grrev", {{M::PC, "PC", {2009, 9, 29}, "Eurogamer, out now (Steam: 2010-02-22)"}}, kGridrunner},
      // Neon Rev: Gridrunner Revolution's Neon scenes alone (the Lightsynth Collection's mod; the game's own date)
      {"neon_rev", {{M::PC, "PC", {2009, 9, 29}, "Gridrunner Revolution's release (Eurogamer)"}}, kLightSynth,
       "GRIDRUNNER REVOLUTION'S NEON"},
      // The Minotaur Project (iOS)
      {"mino_rescue", {{M::iOS, "iOS", {2011, 1, 5}, kIos}}, kMinotaur, "MINOTAUR PROJECT"},
      {"mino_minotron", {{M::iOS, "iOS", {2011, 2, 23}, kIos}}, kMinotaur | kRobotron, "MINOTAUR PROJECT"},
      {"mino_deflex", {{M::iOS, "iOS", {2011, 7, 8}, kIos}}, kMinotaur | kDeflex, "MINOTAUR PROJECT"},
      {"mino_goatup", {{M::iOS, "iOS", {2011, 9, 6}, kIos}}, kMinotaur | kGoatUp, "MINOTAUR PROJECT"},
      {"mino_minos", {{M::iOS, "iOS", {2012, 1, 19}, kIos}}, kMinotaur, "MINOTAUR PROJECT"},
      {"mino_gridrunner", {{M::iOS, "iOS", {2012, 2, 17}, kIos}}, kMinotaur | kGridrunner, "MINOTAUR PROJECT"},
      {"mino_fiveaday", {{M::iOS, "iOS", {2012, 4, 2}, kIos}}, kMinotaur, "MINOTAUR PROJECT"},
      {"mino_superoxwars", {{M::iOS, "iOS", {2012, 6, 24}, kIos}}, kMinotaur, "MINOTAUR PROJECT"},
      {"mino_goatup2", {{M::iOS, "iOS", {2013, 3, 6}, kIos}}, kMinotaur | kGoatUp, "MINOTAUR PROJECT"},
      // TxK: the PS Vita game (February 2014, Wikipedia); its PC beta - the free January 2015 VR demo, run in 2D or VR by
      // Frogacuda's TxKLauncher - on the PC shelf too
      {"txk", {{M::PSVita, "PS VITA", {2014, 2}, "Wikipedia, TxK"}, {M::PC, "PC BETA", {2015, 1}, "the TxK VR demo (Tempest Collection)"}},
       kTempest},
      // Minotaur Rescue VR: Yak & Giles's PC beta 1.01 for the Oculus Rift DK1 (its credits: March 2014; its exe built
      // 9 May 2014, for the Blackpool 2014 show - its readme); flat screen and pad by our helper
      {"mino_rescue_vr", {{M::PC, "PC BETA", {2014, 5, 9}, "its exe's build date (readme: Blackpool 2014)"}}, kMinotaur,
       "OCULUS RIFT DEMO"},
      // Steam
      // (Polybius: first on the PlayStation 4 / PS VR, 9 May 2017 (Wikipedia; the PlayStation Store says the 10th))
      {"polybius", {{M::PC, "PC", {2018, 12, 21}, kSteam}}, 0, "", {2017, 5}, "PLAYSTATION 4 - PS VR"},
      {"t4k", {{M::PC, "PC", {2018, 7, 17}, kSteam}}, kTempest | kAtari},
      {"gr2018", {{M::PC, "PC", {2018, 12, 21}, kSteam}}, kGridrunner | kGoatUp, "MINOTAUR ARCADE VOLUME 1"},
      {"moose_life", {{M::PC, "PC", {2020, 8, 13}, kSteam}}},
      {"akka_arrh", {{M::PC, "PC", {2023, 2, 21}, kSteam}}, kAtari},
      {"jeff_minter_story", {{M::PC, "PC", {2024, 3, 13}, kSteam}}, 0, "LLAMASOFT: THE JEFF MINTER STORY"},
      {"i_robot", {{M::PC, "PC", {2025, 4, 17}, kSteam}}, kAtari},
      // The Lightshow: the Lightsynth Collection's own (v1.0, 2026-11-28) - every light synth mixed live
      {"lightshow", {{M::PC, "PC", {2026, 11, 28}, "the Lightsynth Collection 1.0"}}, kLightSynth, "ALL OF THEM, MIXED LIVE"},
      // Tempest 2500, or Space Horse: our bonus mode (owner 2026-12-14: its own tile, dated December 2026) - native
      // Tempest 2000 with the VLM-1 behind its web
      {"t2500", {{M::PC, "PC", {2026, 12}, "the Tempest Collection's bonus mode (owner)"}}, kTempest | kLightSynth,
       "TEMPEST 2000 + THE VLM-1"},
  };
  for (size_t i = 0; i < t.size(); ++i) t[i].order = int(i);
  return t;
}

int Key(const Date& d) { return d.year * 10000 + d.month * 100 + d.day; }

}  // namespace

const char* MachineName(Machine m) {
  static const char* const kNames[] = {"VIC-20",   "COMMODORE 16", "COMMODORE 64",    "ATARI 8-BIT",
                                       "ZX SPECTRUM", "ATARI ST",  "AMIGA",           "ATARI FALCON",
                                       "ATARI JAGUAR", "NUON", "XBOX 360", "PS VITA", "PC", "iOS"};
  static_assert(std::size(kNames) == size_t(Machine::kCount));
  return kNames[size_t(m)];
}

const char* MachineShort(Machine m) {
  static const char* const kNames[] = {"VIC-20", "C16", "C64", "A8", "SPECTRUM", "ST", "AMIGA", "FALCON", "JAGUAR",
                                       "NUON", "X360", "VITA", "PC", "iOS"};
  static_assert(std::size(kNames) == size_t(Machine::kCount));
  return kNames[size_t(m)];
}

const char* SeriesName(int bit) {
  static const char* const kNames[] = {"MUTANT CAMELS", "GRIDRUNNER", "TEMPEST",       "DEFENDER-LIKES",
                                       "ROBOTRON-LIKES", "HOVER BOVVER", "GOAT UP",    "DEFLEX",
                                       "LIGHT SYNTHS",  "MINOTAUR PROJECT", "ATARI"};
  static_assert(std::size(kNames) == kSeriesCount);
  return bit >= 0 && bit < kSeriesCount ? kNames[bit] : "";
}

std::string Date::Text() const {
  char b[16];
  if (day) std::snprintf(b, sizeof b, "%04d-%02d-%02d", year, month, day);
  else if (month) std::snprintf(b, sizeof b, "%04d-%02d", year, month);
  else std::snprintf(b, sizeof b, "%04d", year);
  return b;
}

std::string Date::Pretty() const {
  static const char* const kMonths[] = {"JAN", "FEB", "MAR", "APR", "MAY", "JUN",
                                        "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"};
  std::string s;
  if (day) s += std::to_string(day) + " ";
  if (month >= 1 && month <= 12) s += std::string(kMonths[month - 1]) + " ";
  return s + std::to_string(year);
}

Date Entry::When() const {
  Date d = releases.empty() ? Date{} : releases.front().date;
  for (const Release& r : releases)
    if (Key(r.date) < Key(d)) d = r.date;
  if (first.year && first.year <= d.year) d = first;
  return d;
}

uint32_t Entry::Machines() const {
  uint32_t m = 0;
  for (const Release& r : releases) m |= 1u << unsigned(r.machine);
  return m;
}

const std::vector<Entry>& All() {
  static const std::vector<Entry> t = MakeTable();
  return t;
}

const Entry* Find(const std::string& id) {
  for (const Entry& e : All())
    if (id == e.id) return &e;
  return nullptr;
}

const Release* On(const Entry& e, Machine m) {
  for (const Release& r : e.releases)
    if (r.machine == m) return &r;
  return nullptr;
}

std::string Detail(const std::string& id, bool steam) {
  const Entry* e = Find(id);
  if (!e) return "";
  // the first release anywhere (owner 2026-12-14: Space Giraffe 2007 on the Xbox 360, Polybius 2017 on the PS4 - not
  // their PC dates), as the year chip and the sort
  std::string s = std::to_string(e->When().year);
  for (const Release& r : e->releases) s += std::string(" - ") + r.label;
  if (steam) s += " - STEAM";
  if (*e->note) s += std::string(" - ") + e->note;
  return s;
}

std::vector<std::string> Check() {
  std::vector<std::string> bad;
  const std::vector<Entry>& t = All();
  for (size_t i = 0; i < t.size(); ++i) {
    if (t[i].releases.empty()) bad.push_back(std::string(t[i].id) + ": no release");
    for (size_t j = 0; j < i; ++j)
      if (std::string(t[i].id) == t[j].id) bad.push_back(std::string(t[i].id) + ": twice");
    if (i == 0) continue;
    // release order: never an earlier year after a later one, nor an earlier known date after a later known date
    const Date a = t[i - 1].When(), b = t[i].When();
    const bool both_dated = a.month && b.month;
    if (b.year < a.year || (both_dated && b.year == a.year && Key(b) < Key(a)))
      bad.push_back(std::string(t[i].id) + " (" + b.Text() + ") after " + t[i - 1].id + " (" + a.Text() + ")");
  }
  return bad;
}

std::string Dump() {
  std::string s;
  for (const Entry& e : All()) {
    s += e.When().Text() + "  " + e.id + "  [" + Detail(e.id) + "]";
    for (int b = 0; b < kSeriesCount; ++b)
      if (e.series & (1u << b)) s += std::string("  #") + SeriesName(b);
    s += "\n";
    for (const Release& r : e.releases)
      s += std::string("      ") + MachineName(r.machine) + " " + r.date.Text() + "  (" + r.source + ")\n";
  }
  for (const std::string& b : Check()) s += "PROBLEM: " + b + "\n";
  return s;
}

const std::vector<std::string>& HowTo(const std::string& id) {
  static const std::vector<std::string> kNone;
  static const std::vector<std::pair<std::string, std::vector<std::string>>> kHowTo = {
      {"traxx",
       {"IT'S ALL ABOUT DRAWING BOXES. The grid is 36 squares; close every one to clear the level.",
        "Your runner paints the rail red behind it. Start from a corner on red rail, run round three sides of a "
        "square and back onto red rail at a corner: the box closes, its outline stays red and scores 30.",
        "The red line only reaches 12 cells - three sides of a square. Go further, or run back over your own line, "
        "and it switches off: the line is wiped. So draw one box at a time, next to red you already have.",
        "The runner moves only while you hold the stick, along the rails. Push a turn early: it's taken at the next "
        "crossing (Enhanced).",
        "Dodge the pursuers: touching one costs a life. Close all four corner squares and, once a level, you can eat "
        "them for a while. F1 / X on the options screen sets how many."}},
      {"batalyx",
       {"SIX GAMES IN ONE, AGAINST ONE CLOCK. The rainbow line over the score runs down while you play any of them; "
        "when it's gone, the game's over. Win each game's icon, go for the score, or both.",
        "Hold RB, point at a game in the ring and let go to switch (LB: the next one). Each remembers where you were. "
        "A game is easy if you first enter it early and harder the later you start it - do your hardest ones first.",
        "1 HALLUCIN-O-BOMBLETS: every shot pushes you the other way - steer by firing. Hitting aliens fills the tally; "
        "flying into them empties it.",
        "2 AMC II: shoot the camels, then hold the stick your way to build speed and warp out.",
        "3 IRIDIS BASE: push the direction the 3 x 3 grid lights, with fire when the middle is lit too - fast.",
        "4 CIPPY ON THE RUN: paint every wall of the corridor; shoot the spheres before they change the panels.",
        "5 SYNCRO II: spin the coloured squares (hold A and push) so every drifting sphere stops dead at once - each "
        "colour is one belt.",
        "6 PSYCHEDELIA: the pause - the clock stops while you're here.",
        "On the title, X sets the level - the game's length: 1 is over an hour, 5 about five minutes."}},
      {"mama_llama",
       {"A HUNDRED WAVES ON A 10 X 10 GRID. Pick a wave on the grid, warp down and fight it, come back, pick the next. "
        "While you're down, every wave you haven't beaten breeds - be quick.",
        "THE GRID: the wave in the flashing square at the bottom right is the one you enter (X / Start). Move the "
        "arrows and hold A to slide a row or column - or (Enhanced) move the white box to any square and press A to "
        "bring it home. A square's picture is its planet; its colour, how many aliens.",
        "Grey squares are No Gos (finished, or overrun at 57 aliens): leaving one in the flashing square costs a "
        "penalty. After a wave, slide its No Go out first - that move is free. The clock on the left drains while you "
        "think.",
        "Devices: Y plants a retroGenesis (drains a square while you fight), B an antiGenesis (freezes it).",
        "IN A WAVE: left / right run, up jumps, down sits to get strength back. The KillDroid does the killing - fly it "
        "with the right stick (or hold A + stick) into things. Get ZAP to zero, then walk into the warpgate. Y aborts.",
        "Many waves are puzzles: ZAP isn't always \"kill everything\". Lose Mama and the game's over. For a gentle "
        "first game, X on the title to the goat, then SHIELDS 9 and GEN RATE 9."}},
      {"mino_rescue_vr",
       {"SHOOT THE ROCKS, COLLECT THE MINOTAURS. The level ends when every rock is gone and every minotaur is "
        "picked up - before they fall into the sun.",
        "Left stick: steer and thrust - the ship turns to where you push, and pushing further goes faster. It fires "
        "by itself.",
        "LT brakes - a full pull holds you still while the stick still turns you. RT boosts, up to 40% faster.",
        "Right stick: left / right rolls the camera, up / down zooms. Click it to level the camera and unzoom.",
        "Menus: look at an option (the stick moves the view) to highlight it, then look at OK. Back: our menu - speed, "
        "view, crosshair."}},
  };
  for (const auto& h : kHowTo)
    if (h.first == id) return h.second;
  return kNone;
}

}  // namespace catalogue
