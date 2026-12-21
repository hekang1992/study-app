import Foundation

struct CanalBoard {
  // A layout lists the size, spring, one U/R/D/L walk per crop, and the
  // quarter-turns to undo when scrambling. Shared paths are a single canal.
  // Every level is available at either age. The puzzles progress from 6 to 32 taps.
  private static let layouts:
    [(width: Int, height: Int, source: Int, paths: [String], scramble: [Int])] = [
      (6, 3, 6, ["RRURRR", "RRDRRR"], [2, 4, 14, 8, 8, 8]),
      (6, 3, 0, ["RRDRDRR", "RRRR"], [2, 3, 8, 8, 8, 9]),
      (6, 3, 5, ["DLULD", "DLULLLLDD"], [1, 3, 6, 10, 10, 10]),
      (6, 3, 0, ["RDDRRRR", "RDDRRUU"], [1, 1, 13, 13, 14, 16]),
      (6, 3, 4, ["RDDLL", "RDLLLLLU"], [5, 5, 10, 11, 11, 11, 16]),
      (6, 3, 17, ["UULLDLU", "UULLDLLLU"], [5, 5, 5, 7, 8, 8, 11]),
      (6, 3, 11, ["DLLLLLU", "DLLUULL"], [2, 9, 12, 12, 12, 14, 17]),
      (6, 3, 3, ["LDDRRRU", "LDLLU"], [6, 6, 7, 8, 8, 14, 16]),
      (6, 3, 5, ["LLLDLLD", "LLLLL"], [1, 3, 6, 6, 6, 7, 8, 8]),
      (6, 3, 2, ["LLDD", "LDDRRRUUR"], [0, 0, 1, 1, 7, 13, 13, 14]),
      (6, 3, 6, ["DRURRURR", "DRRRRRUL"], [3, 3, 4, 7, 13, 13, 13, 15]),
      (6, 3, 16, ["RULLLDLU", "RULLLDLLUU"], [8, 8, 9, 11, 13, 13, 14, 14]),
      (6, 3, 11, ["ULDDLLLLU", "ULLLD"], [2, 2, 3, 5, 13, 14, 16, 16, 16]),
      (6, 3, 12, ["UURR", "URDRRURR"], [0, 1, 6, 6, 7, 7, 9, 15, 15]),
      (6, 3, 12, ["RRRR", "RRULURRRDR"], [1, 3, 4, 4, 7, 10, 10, 10, 15]),
      (6, 3, 16, ["RULLULLL", "RULLLDL"], [1, 3, 3, 8, 9, 9, 14, 17, 17]),
      (6, 3, 6, ["DRUURRRR", "DRRUR"], [1, 3, 4, 8, 12, 12, 12, 14, 14, 14]),
      (6, 3, 13, ["LURRDRRRUU", "LURUR"], [1, 1, 8, 11, 12, 12, 14, 14, 17, 17]),
      (6, 3, 15, ["RRUUL", "RRULLLULLDD"], [2, 5, 5, 6, 8, 9, 10, 17, 17, 17]),
      (6, 3, 6, ["DRRRRUR", "DRUURR"], [1, 7, 10, 10, 12, 13, 13, 15, 16, 16]),
      (7, 3, 6, ["DDLLLLL", "DDLLLUULDLL"], [2, 3, 3, 10, 13, 17, 17, 19, 20, 20, 20]),
      (7, 3, 5, ["RDDLULLUL", "RDDLLLLLUL"], [3, 3, 3, 6, 8, 11, 17, 19, 20, 20, 20]),
      (7, 3, 15, ["LURURDRRRDRUU", "LURURRR"], [3, 7, 7, 8, 9, 12, 12, 19, 19, 19, 20]),
      (7, 3, 13, ["ULLLLLLDR", "ULDDLLU"], [1, 2, 5, 5, 5, 6, 6, 6, 12, 17, 19]),
      (7, 3, 5, ["RDLLLLU", "RDLLLDLLLURUL"], [1, 7, 8, 8, 9, 9, 12, 14, 14, 14, 16, 17]),
      (7, 3, 1, ["LDRDRURDRRURD", "LDRDRURRU"], [7, 7, 9, 11, 12, 12, 15, 16, 16, 17, 17, 19]),
      (7, 3, 0, ["DRRRR", "DRURRRRDDR"], [1, 1, 1, 2, 3, 4, 5, 7, 7, 8, 8, 19]),
      (7, 3, 15, ["LUURRRR", "LUURDRDRRRRU"], [2, 3, 7, 8, 9, 9, 14, 14, 14, 16, 16, 17]),
      (7, 3, 17, ["RRULLLULLD", "RRRUU"], [0, 0, 0, 1, 2, 9, 12, 18, 19, 19, 19, 20, 20]),
      (7, 3, 6, ["DDLLUULLLDDL", "DDLLUULD"], [3, 3, 3, 4, 11, 13, 15, 15, 18, 18, 19, 20, 20]),
      (
        7, 4, 24, ["UULLDLUU", "URDRR", "UURUR"], [4, 4, 8, 10, 11, 11, 14, 14, 15, 15, 18, 25, 26]
      ),
      (
        7, 4, 14, ["DRRURRRRD", "DRRULUR", "DRRURRRUUR"],
        [5, 8, 8, 8, 15, 16, 16, 18, 19, 19, 20, 22, 23]
      ),
      (
        7, 4, 13, ["ULDDL", "ULLLLDLUL", "ULLLLDLDLDR"],
        [1, 2, 2, 5, 6, 6, 8, 14, 14, 15, 15, 19, 19, 21]
      ),
      (
        7, 4, 22, ["RUUR", "RRRRRUULLU", "RULLU"],
        [9, 9, 9, 11, 11, 12, 14, 16, 16, 16, 20, 24, 25, 26]
      ),
      (
        7, 4, 6, ["DLLLDDLL", "DLULL", "DLLLLULL"],
        [1, 5, 9, 9, 9, 10, 11, 12, 12, 13, 13, 17, 24, 24]
      ),
      (
        7, 4, 27, ["LUURU", "LLLLULLD", "LLUUU"],
        [12, 12, 13, 13, 14, 14, 15, 18, 23, 24, 25, 26, 26, 26]
      ),
      (
        7, 4, 7, ["URRRDRRDRDL", "URRRDRRRU", "URDRDRD"],
        [0, 0, 1, 1, 2, 8, 9, 9, 11, 13, 16, 16, 16, 17, 27]
      ),
      (
        7, 4, 21, ["RRUURRUL", "RRURRDRURD", "RRUUL"],
        [4, 4, 9, 10, 11, 11, 16, 16, 17, 18, 23, 25, 26, 26, 26]
      ),
      (
        7, 4, 26, ["LLUURURR", "LLLUUUR", "LLLULLD"],
        [2, 2, 2, 4, 5, 9, 11, 11, 16, 16, 17, 23, 23, 24, 25]
      ),
      (
        7, 4, 6, ["LLDLULLLDDD", "LLDLULLD", "LDDLL"],
        [1, 1, 2, 3, 3, 3, 4, 5, 5, 7, 10, 10, 12, 18, 19]
      ),
      (
        7, 4, 23, ["URURDR", "URUULLL", "URDRRRUUU"],
        [2, 10, 10, 10, 13, 16, 16, 16, 17, 20, 24, 25, 26, 27, 27, 27]
      ),
      (
        7, 4, 7, ["URRRRRDR", "URDDRRRRDR", "URDDD"],
        [0, 0, 1, 1, 1, 3, 4, 12, 12, 12, 15, 16, 17, 18, 26, 26]
      ),
      (
        7, 4, 7, ["URRDDRDRRR", "URRRDRU", "URRDDLDR"],
        [0, 1, 2, 9, 10, 11, 15, 15, 15, 17, 17, 17, 24, 24, 25, 26]
      ),
      (
        7, 4, 0, ["RRDRRRRUL", "RRDRDRRD", "RRDLDDL"],
        [1, 6, 6, 8, 8, 9, 10, 10, 10, 11, 12, 13, 15, 17, 22, 22]
      ),
      (
        7, 4, 0, ["DRDRRDRRR", "DRRURRDRU", "DRRURD"],
        [2, 2, 3, 3, 4, 4, 4, 7, 8, 9, 11, 15, 15, 16, 24, 24, 26]
      ),
      (
        7, 4, 13, ["DLULL", "DLUULLLL", "DDLLLLLULU"],
        [3, 4, 5, 5, 5, 11, 12, 14, 14, 14, 15, 19, 19, 19, 24, 25, 27]
      ),
      (
        7, 4, 1, ["LDRRDRRDR", "LDDDRRR", "LDRRDRRUURR"],
        [4, 4, 7, 7, 9, 9, 11, 16, 16, 17, 18, 18, 21, 21, 22, 23, 25]
      ),
      (
        7, 4, 2, ["LDRRURDRR", "LDRDRRRRD", "LDLDD"],
        [1, 3, 4, 4, 4, 7, 7, 7, 8, 8, 10, 12, 14, 16, 16, 17, 18]
      ),
      (
        7, 4, 27, ["UULLLDLU", "UULLLULLDL", "UULDDLLLL"],
        [1, 1, 1, 3, 8, 10, 10, 10, 11, 12, 13, 13, 16, 16, 17, 19, 20, 24]
      ),
      (
        7, 4, 0, ["DDRDRURRRRDL", "DDRDRURRURRU", "DDRDRR"],
        [7, 11, 12, 13, 14, 15, 15, 15, 17, 18, 18, 20, 20, 22, 22, 23, 23, 27]
      ),
      (
        8, 4, 4, ["LDDDLLUULU", "LDDRURURRD", "LDDRRD"],
        [3, 5, 5, 6, 7, 7, 8, 9, 11, 12, 12, 17, 20, 20, 20, 21, 25, 25]
      ),
      (
        8, 4, 6, ["RDLLLULLDLL", "RDDLLLLLD", "RDDLLDL"],
        [2, 4, 7, 9, 10, 10, 12, 12, 13, 15, 18, 18, 20, 23, 23, 29, 29, 29]
      ),
      (
        8, 4, 7, ["LLLLLLLD", "LDDLDL", "LLLLLDRDLDLL"],
        [0, 0, 2, 2, 2, 4, 5, 10, 10, 11, 14, 19, 19, 21, 25, 26, 29, 29, 29]
      ),
      (
        8, 4, 25, ["LURURURD", "LURRRRURRR", "LURRRDRRRR"],
        [2, 3, 9, 10, 10, 14, 16, 16, 16, 17, 17, 17, 18, 19, 19, 24, 24, 27, 29]
      ),
      (
        8, 4, 0, ["DDRRUUR", "DDDRRRRRU", "DDRRURRRURR"],
        [2, 2, 5, 5, 5, 8, 10, 11, 12, 13, 16, 18, 18, 24, 24, 27, 28, 29, 29]
      ),
      (
        8, 4, 31, ["ULULULLLDLDL", "ULLLDLLL", "UUUL"],
        [2, 2, 3, 4, 10, 10, 13, 13, 14, 17, 20, 22, 22, 22, 23, 23, 26, 27, 28]
      ),
      (
        8, 4, 23, ["UULLLLDLLDDL", "ULLDLDL", "UULLLLDLLLU"],
        [3, 3, 6, 7, 8, 9, 9, 9, 10, 11, 11, 11, 13, 13, 15, 17, 20, 21, 21, 28]
      ),
      (
        8, 4, 1, ["RDLLDDRRR", "RRDRRDDR", "RRDRRURR"],
        [3, 5, 5, 6, 8, 8, 8, 10, 10, 10, 11, 12, 13, 16, 24, 24, 25, 26, 29, 29]
      ),
      (
        8, 4, 1, ["LDRRRDRU", "LDRRRDRRUURDR", "LDDDRRRRRRR"],
        [0, 0, 0, 5, 5, 5, 6, 6, 11, 13, 14, 16, 20, 20, 24, 24, 25, 27, 29, 30]
      ),
      (
        8, 4, 15, ["ULDDLLLD", "ULDLLUR", "ULDDLLLLDLULUU"],
        [4, 4, 6, 6, 6, 7, 8, 13, 16, 16, 17, 17, 18, 18, 20, 21, 22, 25, 25, 26]
      ),
      // 61–70 · 8 × 4 · 4 crops
      (
        8, 4, 19, ["ULLURRRDR", "ULDDRRRR", "ULLURRRRRR", "ULLLDR"],
        [1, 1, 2, 3, 4, 4, 4, 5, 6, 9, 10, 10, 11, 12, 12, 16, 16, 18, 26, 28, 29]
      ),
      (
        8, 4, 15, ["ULLLLLLDL", "ULDD", "ULLLLLDRRDDLUL", "ULDLDD"],
        [2, 2, 2, 3, 4, 5, 6, 9, 10, 11, 12, 13, 14, 14, 19, 19, 20, 21, 28, 28, 28]
      ),
      (
        8, 4, 0, ["RDLDRRUURR", "RDLDRRURRRRDDRU", "RDLDRRURRRD", "RDLDRDRRU"],
        [1, 2, 2, 3, 8, 9, 9, 10, 10, 11, 13, 13, 17, 18, 25, 26, 27, 30, 30, 31, 31]
      ),
      (
        8, 4, 13, ["ULDL", "ULLLLL", "ULLLLDRDLLD", "URRDDLDLLU"],
        [1, 2, 3, 4, 5, 5, 6, 7, 9, 9, 12, 12, 15, 16, 22, 22, 22, 23, 23, 28, 30]
      ),
      (
        8, 4, 25, ["RURDRURRURDDL", "RURDRURUULD", "RURDRURRURU", "RURUULLL"],
        [1, 2, 4, 4, 5, 11, 13, 14, 15, 18, 18, 18, 19, 21, 22, 22, 22, 23, 26, 26, 26, 31]
      ),
      (
        8, 4, 3, ["DRRDDLLLLLURURUL", "DRRDDLULL", "DRRDDLLLLLUU", "DRRDRDR"],
        [2, 12, 13, 16, 16, 17, 17, 17, 19, 20, 21, 21, 22, 22, 25, 26, 27, 28, 29, 29, 30, 30]
      ),
      (
        8, 4, 9, ["DDRRRRURUR", "DDRRULURR", "DDRRRRUUU", "DLUURR"],
        [0, 1, 10, 10, 11, 13, 14, 16, 17, 18, 18, 18, 19, 21, 21, 22, 22, 22, 25, 26, 27, 29]
      ),
      (
        8, 4, 23, ["DLLLUL", "DLLUULLURRR", "DLLUULLLLUR", "DLLUULLLLULDD"],
        [0, 0, 1, 1, 3, 4, 5, 8, 9, 11, 11, 12, 13, 20, 21, 28, 28, 29, 29, 30, 31, 31]
      ),
      (
        8, 4, 20, ["DLULDLUURURD", "DLULDLUURURRDR", "DLULDLULUUR", "DLULDLUURURRRRR"],
        [0, 2, 3, 4, 4, 5, 6, 8, 9, 9, 10, 12, 16, 16, 17, 17, 18, 18, 26, 26, 27, 27, 28]
      ),
      (
        8, 4, 26, ["LURRURDDRRURU", "LURUULDL", "LURRURDDRRULU", "LULD"],
        [1, 2, 2, 2, 9, 10, 11, 16, 17, 17, 18, 19, 21, 21, 22, 23, 25, 25, 28, 28, 29, 30, 30]
      ),
      // 71–80 · 8 × 5 · 4 crops
      (
        8, 5, 12, ["DLULLDLUUR", "DDLDLLL", "DLULLDR", "DDDRRURULU"],
        [0, 8, 9, 9, 10, 11, 11, 17, 17, 17, 20, 22, 23, 27, 28, 28, 30, 30, 33, 34, 37, 38, 38]
      ),
      (
        8, 5, 1, ["RDLL", "RDDRURDDLDLULD", "RDDRURDDRDL", "RDDRURDDRRUURD"],
        [
          2, 9, 10, 11, 12, 12, 12, 14, 15, 15, 15, 18, 18, 19, 22, 25, 26, 28, 28, 29, 29, 34, 37,
          37,
        ]
      ),
      (
        8, 5, 30, ["LDRRUUUULLD", "LDRRUUULDLLDLLLL", "LDRRUUULDLLLLL", "LDRRUUULDLLDDL"],
        [
          5, 6, 7, 14, 14, 15, 15, 18, 20, 20, 20, 22, 22, 23, 25, 27, 28, 31, 36, 37, 37, 38, 39,
          39,
        ]
      ),
      (
        8, 5, 14, ["RDLDD", "RULLLLLDRRDDD", "RULLLLLDRRRDD", "RULLLLLDLULDD"],
        [2, 3, 4, 5, 7, 7, 8, 9, 9, 10, 10, 10, 11, 12, 15, 15, 15, 20, 21, 22, 23, 23, 28, 30]
      ),
      (
        8, 5, 18, ["URRRDRDRDL", "URRRDRDLLDL", "URRULLLLDDD", "URRULLLLDDRU"],
        [
          0, 1, 3, 10, 11, 12, 13, 13, 16, 16, 16, 17, 17, 21, 22, 28, 28, 29, 30, 31, 36, 36, 36,
          39,
        ]
      ),
      (
        8, 5, 32, ["URDRURUURRURDDR", "URULU", "URDRRRRR", "URDRURUURULL"],
        [
          3, 4, 4, 5, 11, 11, 12, 12, 13, 16, 16, 17, 17, 22, 22, 24, 25, 27, 33, 33, 34, 34, 35,
          36, 37,
        ]
      ),
      (
        8, 5, 0, ["DRRURRD", "DDRRRRDRDRR", "DDRRRRDRDRURU", "DDRRDDLULD"],
        [
          3, 4, 8, 9, 10, 10, 10, 16, 17, 18, 19, 20, 20, 24, 25, 25, 25, 26, 31, 34, 34, 34, 37,
          38, 38,
        ]
      ),
      (
        8, 5, 28, ["RUUULDDLDLLD", "RRUU", "RUUURRDDD", "RUUULDDLLULDL"],
        [
          4, 5, 7, 7, 9, 10, 12, 13, 17, 17, 18, 19, 20, 22, 23, 25, 25, 25, 26, 27, 29, 29, 29, 30,
          30,
        ]
      ),
      (
        8, 5, 6, ["DRDDLLDLULULLUURRR", "DRDDLLDLULDLU", "DRDDLULU", "DRDDLLDLULULLLU"],
        [
          1, 1, 3, 9, 14, 15, 15, 15, 16, 17, 18, 19, 21, 21, 22, 22, 27, 27, 28, 30, 31, 34, 34,
          35, 36, 36,
        ]
      ),
      (
        8, 5, 15, ["LDDDL", "LULLLLDDRDDLLLU", "LULLLLDDRDL", "LULDDLUL"],
        [
          2, 2, 2, 3, 5, 6, 12, 12, 13, 14, 14, 18, 20, 20, 21, 21, 22, 27, 30, 32, 33, 34, 35, 35,
          35, 38,
        ]
      ),
      // 81–90 · 9 × 5 · 5 crops
      (
        9, 5, 15, ["LULLLLLDD", "LULLLD", "LULLDRDDD", "LURRRDLD", "LDRDRRDLL"],
        [
          1, 2, 2, 3, 5, 5, 7, 8, 9, 13, 13, 14, 16, 16, 16, 22, 23, 24, 24, 24, 31, 33, 33, 34, 35,
          43,
        ]
      ),
      (
        9, 5, 27, ["DRUURRDRDLLU", "DRUULU", "DRUURRUL", "DRUURRUURDRRD", "DRUURRDRDRRURR"],
        [
          3, 4, 12, 15, 15, 15, 18, 19, 19, 19, 20, 21, 28, 31, 31, 31, 33, 34, 36, 37, 38, 38, 38,
          39, 40, 41,
        ]
      ),
      (
        9, 5, 3, ["LDDLUULDDD", "LDDDDRURRURRUR", "LDDDDRURRUU", "LDDDDRURDRRUR", "LDDDDRUUR"],
        [
          0, 0, 9, 10, 16, 18, 19, 19, 20, 21, 23, 23, 23, 29, 30, 30, 31, 32, 33, 33, 39, 39, 39,
          40, 41, 42, 42,
        ]
      ),
      (
        9, 5, 4, ["DLDRDLLD", "DRRRUL", "DLDRRDRRUR", "DLULLLD", "DRRD"],
        [
          0, 0, 1, 2, 3, 7, 7, 12, 13, 14, 15, 16, 22, 22, 23, 23, 25, 29, 29, 30, 31, 32, 32, 33,
          34, 34, 34,
        ]
      ),
      (
        9, 5, 41, ["URULLLLDL", "URURDRD", "URULUU", "URURRUULD", "URULLLDDLLL"],
        [
          7, 7, 7, 8, 14, 17, 20, 20, 21, 21, 22, 23, 23, 24, 25, 26, 29, 30, 32, 32, 34, 34, 34,
          35, 37, 38, 39,
        ]
      ),
      (
        9, 5, 23,
        ["DRURULLURRRDDD", "DRURULLULDDDLLLL", "DRURULLULDDDLD", "DRURULLULDL", "DRURDDL"],
        [
          4, 5, 6, 8, 8, 8, 13, 13, 13, 14, 14, 14, 15, 22, 24, 24, 25, 25, 26, 28, 29, 30, 31, 32,
          32, 33, 34, 43,
        ]
      ),
      (
        9, 5, 30, ["RUURULLLDLUL", "RUURULLDDL", "RRRDRU", "RUURRDL", "RUURRURDR"],
        [
          1, 3, 4, 5, 5, 7, 7, 7, 10, 11, 11, 12, 13, 14, 15, 16, 16, 21, 21, 24, 31, 32, 33, 33,
          33, 42, 43, 43,
        ]
      ),
      (
        9, 5, 7, ["LLDLU", "LDDRDLLLDLULLU", "LDDRDLLLDLLLL", "LLDDLL", "LDDRDLLLDRRRRU"],
        [
          6, 13, 13, 14, 15, 22, 23, 24, 24, 24, 28, 28, 28, 30, 30, 30, 31, 32, 34, 34, 37, 38, 39,
          40, 41, 43, 44, 44,
        ]
      ),
      (
        9, 5, 10,
        ["LURRDRRURDDDDL", "LURRDRDLDL", "LURRDRRURRDDDD", "LURRDRRURDDL", "LURRDRRURRDRR"],
        [
          0, 2, 2, 4, 4, 4, 5, 6, 6, 9, 11, 12, 13, 13, 13, 14, 15, 16, 20, 21, 23, 24, 29, 32, 33,
          41, 41, 41,
        ]
      ),
      (
        9, 5, 29, ["DLLUURURURRRRR", "DRRRURUU", "DLLUURURRR", "DRRRR", "DRRRURRRUU"],
        [
          2, 3, 4, 5, 6, 10, 10, 10, 11, 11, 12, 18, 19, 19, 24, 26, 27, 32, 32, 32, 33, 34, 35, 35,
          35, 37, 38, 38, 41,
        ]
      ),
      // 91–100 · 10 × 5 · 5 crops
      (
        10, 5, 24, ["URDDLDRR", "UULLLLD", "UURRRRDRD", "UURRRDDRD", "UULLDRDD"],
        [
          0, 1, 2, 2, 4, 4, 4, 5, 6, 7, 8, 12, 12, 12, 13, 13, 14, 14, 17, 18, 19, 23, 28, 28, 34,
          34, 35, 44, 45,
        ]
      ),
      (
        10, 5, 48, ["UUULULLDLDDLULD", "UUULULLDLDDLDLLL", "UUULULLDLLLLU", "URUUUL", "UUULDLDDL"],
        [
          5, 5, 7, 7, 9, 11, 13, 14, 17, 17, 19, 22, 23, 23, 26, 26, 27, 27, 29, 33, 38, 39, 41, 42,
          43, 43, 43, 46, 46,
        ]
      ),
      (
        10, 5, 29,
        [
          "DLDLLLULULURRUL", "DLDLLLULULLDLUUUR", "DLDLLLULURR", "DLDLLLULULLDLULU", "DLDLLURUULUR",
        ],
        [
          1, 5, 5, 6, 13, 14, 15, 15, 20, 20, 21, 21, 22, 22, 23, 23, 23, 24, 24, 25, 27, 32, 34,
          36, 37, 39, 39, 46, 48, 48,
        ]
      ),
      (
        10, 5, 17, ["LDRDLL", "LDLLDLLDR", "LLURRRDDD", "LDLLDLLDLLUR", "LLURRRRDDDDLLL"],
        [
          6, 8, 8, 8, 16, 16, 18, 25, 26, 26, 27, 28, 30, 30, 33, 34, 36, 37, 37, 37, 39, 40, 41,
          42, 42, 47, 48, 49, 49, 49,
        ]
      ),
      (
        10, 5, 0,
        ["RRRDRDLLLDDR", "RRRDRURDDDDLLU", "RRRDRURDDRURR", "RRRDRURDDDDRUR", "RRRDRURDDRRRRD"],
        [
          3, 4, 5, 5, 5, 14, 14, 14, 15, 16, 16, 16, 17, 21, 23, 24, 24, 25, 26, 27, 28, 29, 29, 29,
          35, 36, 41, 43, 44, 45,
        ]
      ),
      (
        10, 5, 45,
        ["RRUUUULLDLULDDR", "RRUUUULLDLULDLDLDL", "RRUUUULLDLULL", "RRURDRUUUU", "RRUUUULLDR"],
        [
          3, 5, 5, 6, 7, 12, 13, 14, 14, 14, 15, 19, 21, 21, 21, 23, 23, 27, 29, 31, 37, 37, 38, 39,
          46, 47, 47, 48, 49, 49,
        ]
      ),
      (
        10, 5, 35, ["UULLLDDDR", "URRRUL", "URUURRRDDD", "UULLLDLDLU", "UULLLLLUR"],
        [
          0, 6, 6, 7, 11, 12, 13, 15, 15, 16, 18, 18, 19, 21, 22, 22, 25, 26, 26, 27, 28, 28, 29,
          30, 30, 30, 31, 32, 42, 42, 42,
        ]
      ),
      (
        10, 5, 5, ["DRDDLLULULLURR", "DRURR", "DRDDLLDRRR", "DRDDLLULULLLU", "DRDDRRRULL"],
        [
          1, 1, 2, 6, 6, 7, 10, 11, 13, 15, 15, 16, 23, 23, 24, 24, 26, 28, 29, 29, 29, 34, 34, 36,
          37, 38, 39, 39, 44, 44, 46,
        ]
      ),
      (
        10, 5, 43,
        [
          "RRRULUURRRRDDD", "RRRULUUULDLLLL", "RRRULUUULLLL", "RRRULUUULDLLLDLD",
          "RRRULUURRRDLDRDL",
        ],
        [
          2, 4, 4, 5, 5, 11, 11, 11, 12, 13, 14, 15, 16, 17, 18, 18, 18, 19, 20, 20, 20, 21, 21, 25,
          27, 29, 38, 39, 46, 46, 48,
        ]
      ),
      (
        10, 5, 21, ["URRRURRRRDDDDRU", "ULURRR", "URRRURRDLD", "URDDLL", "URDRRDDR"],
        [
          1, 2, 4, 4, 5, 6, 7, 10, 10, 11, 12, 13, 15, 15, 16, 22, 22, 23, 24, 24, 24, 31, 32, 34,
          38, 44, 44, 44, 48, 48, 49, 49,
        ]
      ),
    ]
  static var levelCount: Int { layouts.count }
  let columns: Int
  let rows: Int
  let source: Int
  let crops: [Int]
  let cells: [Int]
  private let ports: [[Int]]
  private let start: [Int]
  private(set) var turns: [Int]

  init(level: Int, advanced _: Bool) {
    let layout = Self.layouts[level]
    let w = layout.width
    columns = w
    rows = layout.height
    source = layout.source
    let offsets: [Character: Int] = ["U": 0, "R": 1, "D": 2, "L": 3]
    var endpoints = [Int]()
    var shape = Array(repeating: Set<Int>(), count: w * rows)
    for path in layout.paths {
      var current = layout.source
      for letter in path {
        let d = offsets[letter]!
        let next = current + [-w, 1, w, -1][d]
        precondition(shape.indices.contains(next) && abs(next % w - current % w) <= 1)
        shape[current].insert(d)
        shape[next].insert((d + 2) % 4)
        current = next
      }
      endpoints.append(current)
    }
    crops = endpoints
    cells = shape.indices.filter { !shape[$0].isEmpty }
    ports = shape.map { $0.sorted() }
    var angles = Array(repeating: 0, count: w * rows)
    for i in layout.scramble { angles[i] = (angles[i] + 3) % 4 }
    start = angles
    turns = angles
  }

  // Start at the source and suggest only the first misaligned piece.
  // Rotating a straight by 180° already gives a valid connection.
  var hint: Int? {
    guard !solved else { return nil }
    var seen = Set([source])
    var queue = [source]
    var cursor = 0
    while cursor < queue.count {
      let cell = queue[cursor]
      cursor += 1
      if openings(cell).sorted() != ports[cell] { return cell }
      for d in ports[cell] {
        if let next = neighbor(cell, direction: d), seen.insert(next).inserted {
          queue.append(next)
        }
      }
    }
    return nil
  }

  // Clockwise N, E, S, W. The spring and the planted beds do not rotate.
  func canTurn(_ i: Int) -> Bool { ports.indices.contains(i) && ports[i].count > 1 }
  func openings(_ i: Int) -> [Int] { ports[i].map { ($0 + turns[i]) % 4 } }
  @discardableResult mutating func turn(_ i: Int) -> Bool {
    guard canTurn(i) else { return false }
    turns[i] += 1
    return true
  }
  mutating func reset() { turns = start }

  func neighbor(_ i: Int, direction d: Int) -> Int? {
    let j = i + [-columns, 1, columns, -1][d]
    guard ports.indices.contains(j), abs(i % columns - j % columns) <= 1 else { return nil }
    return j
  }

  struct Stream {
    let depth: [Int: Int]
    let inlets: [Int: Int]
    let leaks: [Int: [Int]]
  }

  var distances: [Int: Int] { stream.depth }

  // Record the upstream edge on first arrival. A newly wet neighbour is
  // never allowed to reverse the current in a branch that already filled.
  var stream: Stream {
    var inlets = [Int: Int]()
    var leaks = [Int: [Int]]()
    var depth = [source: 0]
    var queue = [source]
    var head = 0
    while head < queue.count {
      let current = queue[head]
      head += 1
      for d in openings(current) {
        guard let j = neighbor(current, direction: d), openings(j).contains((d + 2) % 4) else {
          leaks[current, default: []].append(d)
          continue
        }
        guard depth[j] == nil else { continue }
        inlets[j] = (d + 2) % 4
        depth[j] = depth[current]! + 1
        queue.append(j)
      }
    }
    return Stream(depth: depth, inlets: inlets, leaks: leaks)
  }
  // Drain only the rotated tile and its downstream branches during an edit.
  func retained(_ wet: Set<Int>, turning cell: Int) -> Set<Int> {
    let water = stream
    var kept = Set<Int>()
    for i in water.depth.keys.sorted(by: { water.depth[$0]! < water.depth[$1]! })
    where wet.contains(i) && i != cell {
      if i == source {
        kept.insert(i)
      } else if let inlet = water.inlets[i], let parent = neighbor(i, direction: inlet),
        kept.contains(parent)
      {
        kept.insert(i)
      }
    }
    return kept
  }

  var solved: Bool {
    let wet = distances
    return crops.allSatisfy { wet[$0] != nil }
  }
}
