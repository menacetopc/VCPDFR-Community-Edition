# To be tested in the game

The automatic tests check the scripts, the plugins and the launcher, but not the game itself. Nothing on this list has been seen in the game yet. Take a point off when it works; if it does not, open an issue with your `vise.log`.

## Start

- [ ] `health:` in `vise.log` says `ok` for `core`, `gear` and `ui`
- [ ] A career from Leonida Dispatch is still there

## Equipment

- [ ] Put the uniform on and take it off
- [ ] Pistol, Taser and the SWAT rifle with its parts

## Arrest and radio

- [ ] Arrest of a standing person: both lined up, not inside each other
- [ ] LB or Tab held: the radio hint beside the weapon wheel, for the device in use
- [ ] LB and D-pad down pressed together open the radio
- [ ] After answering a call the radio is put away
- [ ] Backup units, roadblocks and garage cars face the right way

## Searching

- [ ] From the radio: a person and each part of a car. The finds appear at the bottom, green legal, red illegal
- [ ] On duty Y next to a body searches it, the game's looting is off
- [ ] Off duty looting works as usual
- [ ] Knocked out people can be searched as well

## Handcuffs on the ground

- [ ] The second Y: the officer kneels down, the person stays on the ground and does not twitch, turn or get up
- [ ] The hands are behind the back and the handcuffs sit on the wrists
- [ ] The person lies still until the ambulance comes
- [ ] The prisoner transport refuses, the ambulance comes to the person and takes them along
- [ ] After a shootout the person is not removed when the call ends

## Evidence and crime scene

- [ ] The backpack sits on the back, the right way round, and moves with the body
- [ ] At the trunk: it opens, the backpack lies in it, it closes again
- [ ] At the station: take it out, hand it in, experience and verdict follow
- [ ] No new call while evidence is not handed in, one again afterwards
- [ ] A weapon found in a traffic stop and handed in: charges and full bonus
- [ ] After a shootout only one of the traces secured: no charges, no experience. All of them: charges and full bonus
- [ ] After a restart the evidence is still there
- [ ] After a shootout: numbered markers at the weapons, the cartridge cases and the photo
- [ ] Taking the photo: viewfinder and flash

## Police computer

- [ ] The page opens at `http://localhost:8765` and from the radio
- [ ] Name, license and car appear after the checks, calls and cases follow
- [ ] Accept, backup and photo work from the page
- [ ] The photo of the crime scene is a real picture and not black
- [ ] The phone can open it with the PIN
- [ ] The game runs as smoothly as before with the page open

## Departments and database

- [ ] The career so far belongs to the department of the uniform
- [ ] At another station the duty menu offers its department: Cadet, $750, its uniform
- [ ] Back again: rank, money, weapons and uniform are as before, also after a restart
- [ ] As a Cadet the SWAT patrol is grey and names the rank, as a Sergeant it works
- [ ] Prisoner transport: the van stops on the road, the officer fetches the prisoner, both get in, it leaves. Once on the street, once in a yard. If not: the lines with `transport:` and `scene: van unit` in the log
- [ ] The transport officer holds the prisoner's arm on the way to the van
- [ ] Radio, "Hold the prisoner's arm": hand on the arm, they walk, run and stop with you. At a wall or in a doorway they go behind you, then the arm is taken again. Into the car: they let go and get in
- [ ] Hand on the holster (Z, LB + D-pad right): the right hand is at the holster, the legs walk normally. Running, a car or a drawn weapon ends it
- [ ] LB + D-pad right does nothing else in the game
- [ ] Flashlight in the weapon wheel after the start of the shift, the pistol is still there
- [ ] At night with the flashlight in the hand at the windows of a stopped car: a message for each window
- [ ] The locker shows only the uniforms of the department
- [ ] Highway Patrol: patrol and motorcycle uniform
- [ ] New stations: Belville, Waning Sands, Kelly County (state prison), Lummox County (in the building of the Highway Patrol)
- [ ] Which building near the Evergreen Mall is the Leonard County Sheriff, which one the Waning Sands police
- [ ] Reset one department and take it back
- [ ] Leaving the zone: one message, no calls. Coming back: calls again
- [ ] `scripts/vcpdfr_mdt/vcpdfr.db` appears and grows

## Plugins

- [ ] ExampleCallouts is found, its callout is offered, chase and end work
- [ ] The van and its driver appear on a road, the driver sits in it
- [ ] Declining removes them
- [ ] A plugin with a mistake is named in `vise.log` and nothing else stops

## Your own settings

- [ ] A changed value in `settings.luau` works and survives an update

## Other mods

- [ ] `examples/harbor_calls.luau` adds its two calls
