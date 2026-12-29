#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p work
run_suite() {
    swiftc -module-cache-path work/FarmModuleCache "Island/$1.swift" "${@:3}" "Tests/${2}Tests.swift" -o "work/${2}Tests"
    "work/${2}Tests"
    echo "PASS $2"
}
run_suite Patterns Pattern
run_suite NumberBond NumberBond
run_suite IslandProgress IslandProgress
run_suite Puzzles SceneLogic
swiftc -module-cache-path work/FarmModuleCache Island/DiveBoard.swift Tests/DiveTests.swift -o work/DiveTests
work/DiveTests
run_suite Machine Machine
run_suite WorkshopBook WorkshopBook
run_suite WorkshopDrive WorkshopDrive
swiftc -module-cache-path work/FarmModuleCache Island/ModuleBuild.swift Tests/ModuleBuildTests.swift -o work/ModuleBuildTests
cp Island/ModuleList.json Island/Workshop.json work/
work/ModuleBuildTests
swiftc -module-cache-path work/FarmModuleCache Island/ModuleBuild.swift Island/IslandJournal.swift Tests/JourneyTests.swift -o work/JourneyTests
work/JourneyTests
swiftc -module-cache-path work/FarmModuleCache Island/WorkshopMotion.swift Island/WorkshopAction.swift Tests/WorkshopMotionTests.swift -o work/WorkshopMotionTests
work/WorkshopMotionTests
run_suite RailBoard Rail
run_suite IslandCircuit IslandCircuit Island/AtlasLayout.swift
run_suite DockBoard Dock
run_suite AtlasMotion AtlasMotion
run_suite MeadowWalk Meadow Island/AtlasLayout.swift
run_suite SchoolRound AnimalSchool Island/MeadowWalk.swift Island/AtlasLayout.swift
swiftc -module-cache-path work/FarmModuleCache Island/AtlasLayout.swift Island/AtlasMotion.swift Tests/AtlasLayoutSamples.swift -o work/AtlasLayoutSamples
work/AtlasLayoutSamples | python3 Tests/atlas_clearance.py
run_suite CanalBoard Canal
run_suite ForestLogic Forest
python3 -B -m unittest discover -s Tests
python3 Tests/art.py
python3 Tests/workshop_art.py
python3 Tests/test_expansion.py
swiftc -module-cache-path work/FarmModuleCache Island/WorkshopAction.swift Island/WorkshopDrive.swift Tests/ClearanceSamples.swift -o work/ClearanceSamples
work/ClearanceSamples > work/clearance.dat
python3 Tests/clearance.py
