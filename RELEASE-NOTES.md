# VCPDFR Community Edition 1.0.0

First version, based on Leonida Dispatch 1.1.12-fr.3.50 by Fritix. Not fully tested in the game yet.

## New

- New launcher with its own design. Updates come from this repository.
- A hint beside the weapon wheel (LB or Tab) shows how to open the radio.
- The mod is now called `vcpdfr` in the game files, the menus and the saved career. The launcher takes over a career from Leonida Dispatch and keeps a copy of the original.
- Calls on the controller are answered by radio: hold LB, then D-pad down.

- Searching instead of looting: on duty, Y searches a body. In every search, also of people and vehicles, the finds appear as pictures: green is legal, red is illegal.
- After a fight: once a person on the ground has been searched, Y handcuffs them where they lie. An ambulance takes them away.
- Evidence: illegal finds go into your backpack, into the trunk and to the station, where the prosecution decides about charges and your bonus. After a shooting there is a crime scene with weapons, cartridge cases and a photo.
- A police computer in the browser: case files with pictures and verdict, lookup, plate reader, reports, and the whole radio. Also on your phone.
- 17 departments with a career, a patrol zone and uniforms of their own, and a database that keeps your progress.
- Prisoner transport: the van stops on the road next to the prisoner and takes them along, even from a yard or without a rear seat.
- Officers hold a prisoner by the arm, with the cuffed steps of the game. You can do it too.
- Hand on the holster: a warning between talking and drawing. People calm down, get nervous, give up or draw.
- Flashlight: part of the equipment, shows at night what lies open in a stopped car.
- SWAT duty has to be earned: from the rank of Sergeant on, in each department on its own.
- A plugin SDK laid out like LSPDFR: others can write callouts and plugins for VCPDFR.
- Your own settings and modules, in a folder no update touches.
- An API for other mods: own calls, state and events.
- All plugins are built from open source code. `leonida_native.asi` is no longer needed.
- A self check in `vise.log` (`health:`) shows which parts are running.

## Fixed

- Arrests: both characters are lined up correctly and no longer stand inside each other.
- Headings of backup units, roadblocks, helicopters, garage vehicles and more.
- Pressing LB and the D-pad at the same time also opens the radio.
