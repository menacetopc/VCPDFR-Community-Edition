<!-- Written by tools/build-reference.py. Change the code, then run it again. -->
# Game functions

242 functions of the game and of VISE that VCPDFR calls. The signature is the one of `vise.native.call`: `h` entity handle, `i32`/`u32`/`u64` whole numbers, `f32` decimal number, `b` yes or no, `v3` position, `buf` memory; after `->` what comes back.

## CAMERA

| Function | Signature | Used in |
| --- | --- | --- |
| `CAMERA::CREATE_CAMERA_WITH_PARAMS` | `u32,v3,v3,f32,b,i32->i32` | `garage/showroom.luau`, `technique/native.luau` |
| `CAMERA::DESTROY_CAM` | `i32,b->` | `garage/showroom.luau`, `technique/native.luau` |
| `CAMERA::GET_GAMEPLAY_CAM_COORD` | `->v3` | `affichage/markers.luau` |
| `CAMERA::GET_GAMEPLAY_CAM_ROT` | `i32->v3` | `affichage/hud_unit.luau`, `affichage/markers.luau`, `militaire/affichage.luau` |
| `CAMERA::IS_AIM_CAM_ACTIVE` | `->b` | `controles/command.luau` |
| `CAMERA::IS_SCREEN_FADED_IN` | `->b` | `vcpdfr.luau` |
| `CAMERA::RENDER_SCRIPT_CAMS` | `b,b,i32,b,b,i32->` | `garage/showroom.luau`, `technique/native.luau` |
| `CAMERA::SET_CAM_ACTIVE` | `i32,b->` | `garage/showroom.luau`, `technique/native.luau` |
| `CAMERA::SET_CAM_COORD` | `i32,v3,b->` | `garage/showroom.luau`, `technique/native.luau` |
| `CAMERA::SET_CAM_ROT` | `i32,v3,i32,b->` | `garage/showroom.luau`, `technique/native.luau` |

## CLOCK

| Function | Signature | Used in |
| --- | --- | --- |
| `CLOCK::GET_CLOCK_HOURS` | `->i32` | `affichage/hud_unit.luau`, `controles/readiness.luau`, `militaire/service.luau`, `technique/plugin_world.luau` and 1 more |
| `CLOCK::GET_CLOCK_MINUTES` | `->i32` | `affichage/hud_unit.luau`, `militaire/service.luau` |

## ENTITY

| Function | Signature | Used in |
| --- | --- | --- |
| `ENTITY::ATTACH_ENTITY_TO_ENTITY` | `h,h,i32,v3,v3,b,b,b,b,i32->` | `controles/escort.luau`, `controles/evidence.luau` |
| `ENTITY::DETACH_ENTITY` | `h,b,b->` | `controles/escort.luau`, `technique/native.luau` |
| `ENTITY::DOES_ENTITY_EXIST` | `h->b` | `carriere/uniform.luau`, `suspects/traffic.luau`, `vcpdfr.luau`, `vcpdfr_core/group.rs` and 3 more |
| `ENTITY::FREEZE_ENTITY_POSITION` | `h,b->` | `carriere/officer.luau`, `carriere/uniform.luau`, `garage/showroom.luau`, `militaire/acteurs.luau` and 13 more |
| `ENTITY::GET_ENTITY_ALPHA` | `h->i32` | `missions/shootout.luau` |
| `ENTITY::GET_ENTITY_ANIM_CURRENT_TIME` | `h,u32,u32->f32` | `controles/escort.luau` |
| `ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME` | `h,u32->i32` | `controles/command.luau`, `controles/downed.luau`, `controles/evidence.luau` |
| `ENTITY::GET_ENTITY_COORDS` | `h,b->v3` | `carriere/uniform.luau`, `technique/native.luau`, `vcpdfr.luau`, `vcpdfr_core/backup.rs` and 4 more |
| `ENTITY::GET_ENTITY_FORWARD_VECTOR` | `h->v3` | `affichage/markers.luau`, `carriere/locker.luau`, `carriere/uniform.luau`, `controles/bord_de_route.luau` and 25 more |
| `ENTITY::GET_ENTITY_HEADING` | `h->f32` | `carriere/officer.luau`, `controles/command.luau`, `controles/downed.luau`, `controles/escort.luau` and 1 more |
| `ENTITY::GET_ENTITY_HEALTH` | `h->i32` | `carriere/locker.luau`, `militaire/armement.luau`, `missions/shootout.luau`, `radio/central.luau` and 3 more |
| `ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND` | `h,b->f32` | `militaire/service.luau` |
| `ENTITY::GET_ENTITY_MAX_HEALTH` | `h->i32` | `carriere/locker.luau`, `controles/downed.luau`, `missions/scene.luau`, `radio/central.luau` and 2 more |
| `ENTITY::GET_ENTITY_MODEL` | `h->u64` | `affichage/markers.luau`, `carriere/locker.luau`, `carriere/modify.luau`, `carriere/officer.luau` and 17 more |
| `ENTITY::GET_ENTITY_SPEED` | `h->f32` | `suspects/foot.luau`, `vcpdfr.luau`, `vcpdfr_core/backup.rs`, `vcpdfr_core/group.rs` and 1 more |
| `ENTITY::GET_ENTITY_TYPE` | `h->i32` or `h->u32` | `suspects/traffic.luau`, `vcpdfr.luau` |
| `ENTITY::GET_ENTITY_VELOCITY` | `h,i32->v3` | `militaire/acteurs.luau` |
| `ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE` | `h,i32->v3` | `controles/command.luau`, `controles/downed.luau`, `controles/evidence.luau` |
| `ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY` | `h,h,b,b->b` | `militaire/armement.luau` |
| `ENTITY::HAS_ENTITY_CLEAR_LOS_TO_COORD` | `h,v3,b,b->b` | `controles/escort.luau`, `militaire/service.luau`, `missions/shootout.luau` |
| `ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY` | `h,h->b` | `controles/escort.luau` |
| `ENTITY::IS_ENTITY_A_MISSION_ENTITY` | `h->b` | `renforts/backup.luau` |
| `ENTITY::IS_ENTITY_DEAD` | `h->b` | `controles/evidence.luau`, `militaire/acteurs.luau` |
| `ENTITY::IS_ENTITY_PLAYING_ANIM` | `h,u32,u32,i32->b` | `controles/command.luau`, `controles/downed.luau`, `controles/escort.luau`, `controles/readiness.luau` |
| `ENTITY::IS_ENTITY_VISIBLE` | `h->b` | `missions/shootout.luau` |
| `ENTITY::SET_ENTITY_ALPHA` | `h,i32,b->` | `renforts/parked_support.luau`, `suspects/suspect.luau` |
| `ENTITY::SET_ENTITY_AS_MISSION_ENTITY` | `h,b,b->` | `carriere/officer.luau`, `carriere/uniform.luau`, `controles/downed.luau`, `garage/showroom.luau` and 18 more |
| `ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED` | `buf->` | `missions/scene.luau`, `renforts/backup.luau`, `renforts/group.luau`, `renforts/partner.luau` and 2 more |
| `ENTITY::SET_ENTITY_COLLISION` | `h,b,b,b->` | `carriere/officer.luau`, `carriere/uniform.luau`, `controles/evidence.luau`, `garage/showroom.luau` and 3 more |
| `ENTITY::SET_ENTITY_COORDS_NO_OFFSET` | `h,v3,b,b,b,f32->` | `carriere/officer.luau`, `controles/command.luau`, `controles/downed.luau`, `controles/escort.luau` and 14 more |
| `ENTITY::SET_ENTITY_HEADING` | `h,f32->` | `carriere/locker.luau`, `carriere/officer.luau`, `controles/command.luau`, `controles/downed.luau` and 14 more |
| `ENTITY::SET_ENTITY_HEALTH` | `h,i32,u64,u64,b,b->` | `carriere/locker.luau`, `controles/downed.luau`, `missions/scene.luau`, `vcpdfr.luau` and 1 more |
| `ENTITY::SET_ENTITY_INVINCIBLE` | `h,b->` | `gyrophares/lights.luau`, `militaire/armement.luau`, `missions/scene.luau`, `renforts/backup.luau` and 2 more |
| `ENTITY::SET_ENTITY_LOD_DIST` | `h,i32->` | `militaire/acteurs.luau` |
| `ENTITY::SET_ENTITY_NO_COLLISION_ENTITY` | `h,h,b->` | `controles/command.luau`, `controles/downed.luau` |
| `ENTITY::SET_ENTITY_ROTATION` | `h,v3,i32,b->` | `militaire/acteurs.luau`, `militaire/service.luau`, `technique/native.luau` |
| `ENTITY::SET_ENTITY_VELOCITY` | `h,v3->` | `militaire/acteurs.luau`, `militaire/service.luau` |
| `ENTITY::SET_ENTITY_VISIBLE` | `h,b->` | `carriere/officer.luau`, `carriere/uniform.luau`, `garage/showroom.luau`, `gyrophares/lights.luau` and 9 more |
| `ENTITY::SET_VEHICLE_AS_NO_LONGER_NEEDED` | `buf->` | `garage/showroom.luau`, `missions/scene.luau`, `renforts/backup.luau`, `renforts/parked_support.luau` and 1 more |
| `ENTITY::_DELETE_ENTITY_DEFERRED` | `h->` | `vcpdfr.luau` |
| `ENTITY::_GET_ENTITIES_NEAR_POINT` | `v3,f32,i32,i32->i32` | `militaire/acteurs.luau` |

## FIRE

| Function | Signature | Used in |
| --- | --- | --- |
| `FIRE::ADD_EXPLOSION` | `v3,i32,f32,b,b,f32->` | `militaire/armement.luau` |
| `FIRE::ADD_OWNED_EXPLOSION` | `h,v3,i32,f32,b,b,f32->` | `militaire/armement.luau` |
| `FIRE::IS_EXPLOSION_IN_SPHERE` | `i32,v3,f32->b` | `militaire/armement.luau` |

## GRAPHICS

| Function | Signature | Used in |
| --- | --- | --- |
| `GRAPHICS::GET_ACTUAL_SCREEN_RESOLUTION` | `buf,buf->` | `affichage/markers.luau` |
| `GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD` | `v3,buf,buf->b` | `affichage/markers.luau`, `militaire/affichage.luau`, `missions/crime_scene.luau`, `suspects/suspect.luau` |

## HUD

| Function | Signature | Used in |
| --- | --- | --- |
| `HUD::_SET_NEW_WAYPOINT_AT_COORD` | `f32,f32,f32,i32->` | `vcpdfr.luau` |

## INVENTORY

| Function | Signature | Used in |
| --- | --- | --- |
| `INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED` | `h,h,b->b` | `carriere/uniform.luau` |

## ITEMSETS

| Function | Signature | Used in |
| --- | --- | --- |
| `ITEMSETS::CREATE_ITEMSET` | `b->i32` | `militaire/acteurs.luau` |
| `ITEMSETS::DESTROY_ITEMSET` | `i32->` | `militaire/acteurs.luau` |
| `ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET` | `i32,i32->i32` | `militaire/acteurs.luau` |

## MAP

| Function | Signature | Used in |
| --- | --- | --- |
| `MAP::GET_BLIP_COORDS` | `i32->v3` | `affichage/reperes.luau` |
| `MAP::IS_WAYPOINT_ACTIVE` | `->b` | `vcpdfr.luau` |
| `MAP::SET_BLIP_COORDS` | `i32,v3->b` | `radio/central.luau`, `vcpdfr.luau` |
| `MAP::SET_WAYPOINT_OFF` | `->` | `vcpdfr.luau` |
| `MAP::_BLIP_SET_TEXT_BY_HASH` | `i32,u32->` | `vcpdfr.luau` |
| `MAP::_GET_WAYPOINT_COORDS` | `->v3` | `vcpdfr.luau` |

## MISC

| Function | Signature | Used in |
| --- | --- | --- |
| `MISC::GET_FRAME_COUNT` | `->i32` | `affichage/reperes.luau` |
| `MISC::GET_GAME_TIMER` | `->i32` | `technique/resume.luau`, `vcpdfr.luau` |
| `MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD` | `v3,buf,buf->b` | `suspects/suspect.luau` |
| `MISC::GET_MODEL_DIMENSIONS` | `u64,buf,buf->` | `renforts/roadblock.luau` |
| `MISC::IS_POSITION_OCCUPIED` | `v3,f32,b,b,b,b,b,h,b->b` | `controles/bord_de_route.luau`, `renforts/backup.luau`, `renforts/parked_support.luau`, `renforts/roadblock.luau` |
| `MISC::SET_MISSION_FLAG` | `b->` | `carriere/uniform.luau` |
| `MISC::_COPY_PED_OUTFIT_TO_COLLECTION` | `h,i32->b` | `carriere/uniform.luau` |
| `MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION` | `i32->h` | `carriere/uniform.luau` |
| `MISC::_HAS_OUTFIT_REQUEST_LOADED` | `h->b` | `carriere/uniform.luau` |
| `MISC::_INSERT_OUTFIT_COLLECTION_ITEM` | in a plugin | `vcpdfr_gear/main.cpp` |
| `MISC::_RELEASE_OUTFIT_COLLECTION` | `i32->` | `carriere/uniform.luau` |
| `MISC::_REMOVE_OUTFIT_COLLECTION_ITEM` | in a plugin | `vcpdfr_gear/main.cpp` |
| `MISC::_REQUEST_OUTFIT_COLLECTION` | `->i32` | `carriere/uniform.luau` |

## OBJECT

| Function | Signature | Used in |
| --- | --- | --- |
| `OBJECT::DOES_OBJECT_OF_TYPE_EXIST_AT_COORDS` | in a plugin | `vcpdfr_core/locker.rs` |
| `OBJECT::GET_CLOSEST_OBJECT_OF_TYPE` | `v3,f32,u64,u64,b->h` | `controles/evidence.luau`, `renforts/roadblock.luau` |
| `OBJECT::_GET_DOOR_OPEN_RATIO` | `u64->f32` | `carriere/uniform.luau` |
| `OBJECT::_SET_DOOR_OPEN_RATIO` | `u64,f32,b,b->` | `carriere/uniform.luau` |

## PAD

| Function | Signature | Used in |
| --- | --- | --- |
| `PAD::DISABLE_CONTROL_ACTION` | `i32,u32,b->` | `commandes/partage.luau`, `controles/command.luau`, `controles/downed.luau`, `controles/search.luau` and 2 more |
| `PAD::IS_CONTROL_PRESSED` | `i32,u32->b` | `affichage/reperes.luau`, `militaire/armement.luau` |

## PATH

| Function | Signature | Used in |
| --- | --- | --- |
| `PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING` | `v3,buf,buf,i32->b` | `renforts/backup.luau`, `renforts/roadblock.luau`, `technique/plugin_world.luau` |
| `PATH::IS_POINT_ON_ROAD` | `v3->b` | `suspects/suspect.luau` |
| `PATH::_GET_POSITION_BY_SIDE_OF_ROAD_USING_HEADING` | `v3,f32,buf,buf->b` | `controles/bord_de_route.luau` |

## PED

| Function | Signature | Used in |
| --- | --- | --- |
| `PED::ADD_RELATIONSHIP_GROUP` | `u32,buf->b` | `missions/shootout.luau` |
| `PED::CREATE_GROUP` | `->h` | `renforts/group.luau` |
| `PED::DOES_GROUP_EXIST` | `h->b` | `renforts/group.luau` |
| `PED::GET_CLOSEST_PED` | `v3,f32,b,b,buf,b,b,b,i32->b` | `carriere/officer.luau`, `missions/shootout.luau`, `renforts/parked_support.luau`, `suspects/traffic.luau` |
| `PED::GET_PED_GROUP_INDEX` | `h->h` | `renforts/group.luau`, `vcpdfr_core/group.rs` |
| `PED::GET_PED_NEARBY_PEDS` | `h,buf,i32->` | `suspects/traffic.luau` |
| `PED::GET_PED_NEARBY_VEHICLES` | `h,buf->` | `suspects/traffic.luau` |
| `PED::GET_PED_RELATIONSHIP_GROUP_HASH` | `h->i32` or `h->u32` | `carriere/officer.luau`, `carriere/uniform.luau`, `missions/shootout.luau`, `renforts/group.luau` and 2 more |
| `PED::GET_VEHICLE_PED_IS_USING` | `h,b->h` | `vcpdfr.luau`, `vcpdfr_core/group.rs` |
| `PED::IS_PED_DEAD_OR_DYING` | `h,b->b` | `vcpdfr.luau` |
| `PED::IS_PED_FATALLY_INJURED` | `h->b` | `controles/downed.luau`, `missions/shootout.luau` |
| `PED::IS_PED_INCAPACITATED` | in a plugin | `controles/downed.luau` |
| `PED::IS_PED_IN_ANY_VEHICLE` | `h,b,b,b->b` | `vcpdfr.luau` |
| `PED::IS_PED_IN_COMBAT` | `h,h->b` | `controles/downed.luau`, `militaire/service.luau`, `missions/shootout.luau`, `renforts/group.luau` and 3 more |
| `PED::IS_PED_IN_MELEE_COMBAT` | `h->b` | `controles/readiness.luau` |
| `PED::IS_PED_JUMPING` | `h->b` | `controles/readiness.luau` |
| `PED::IS_PED_MALE` | `h->b` | `carriere/locker.luau`, `carriere/uniform.luau`, `controles/command.luau` |
| `PED::IS_PED_ON_FOOT` | `h->b` | `suspects/foot.luau` |
| `PED::IS_PED_PERFORMING_MELEE_ACTION` | `h->b` | `carriere/uniform.luau` |
| `PED::IS_PED_RAGDOLL` | `h->b` | `controles/downed.luau`, `controles/escort.luau`, `controles/readiness.luau`, `missions/shootout.luau` and 1 more |
| `PED::IS_PED_SHOOTING` | `h->b` | `carriere/uniform.luau`, `militaire/armement.luau`, `renforts/group.luau`, `vcpdfr.luau` |
| `PED::REMOVE_PED_FROM_GROUP` | `h->` | `renforts/group.luau` |
| `PED::REMOVE_RELATIONSHIP_GROUP` | `u32->` | `missions/shootout.luau` |
| `PED::RESURRECT_PED` | `h->` | `controles/downed.luau` |
| `PED::REVIVE_INJURED_PED` | `h->` | `controles/downed.luau` |
| `PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS` | `h,b->` | `militaire/service.luau`, `renforts/group.luau`, `renforts/partner.luau`, `suspects/foot.luau` and 2 more |
| `PED::SET_DRIVER_ABILITY` | in a plugin | `vcpdfr_core/backup.rs` |
| `PED::SET_DRIVER_AGGRESSIVENESS` | in a plugin | `vcpdfr_core/backup.rs` |
| `PED::SET_ENABLE_HANDCUFFS` | `h,b,b->` | `controles/command.luau`, `controles/downed.luau` |
| `PED::SET_GROUP_FORMATION` | `h,i32->` | `renforts/group.luau` |
| `PED::SET_GROUP_SEPARATION_RANGE` | `h,f32->` | `renforts/group.luau` |
| `PED::SET_PED_AS_GROUP_LEADER` | `h,h,b->` | `renforts/group.luau` |
| `PED::SET_PED_AS_GROUP_MEMBER` | `h,h->` | `renforts/group.luau` |
| `PED::SET_PED_COMBAT_ATTRIBUTES` | `h,i32,b->` | `missions/shootout.luau`, `renforts/group.luau` |
| `PED::SET_PED_CONFIG_FLAG` | `h,i32,b->` | `renforts/group.luau` |
| `PED::SET_PED_GROUP_MEMBER_PASSENGER_INDEX` | `h,i32->` | `renforts/group.luau` |
| `PED::SET_PED_INTO_VEHICLE` | `h,h,i32->` | `garage/showroom.luau`, `gyrophares/lights.luau`, `militaire/acteurs.luau`, `militaire/missions.luau` and 9 more |
| `PED::SET_PED_KEEP_TASK` | `h,b->` | `technique/plugin_world.luau`, `vcpdfr.luau` |
| `PED::SET_PED_MOVE_RATE_OVERRIDE` | `h,f32->` | `suspects/armed.luau`, `suspects/foot.luau` |
| `PED::SET_PED_RELATIONSHIP_GROUP_DEFAULT_HASH` | `h,u32->` | `renforts/group.luau` |
| `PED::SET_PED_RELATIONSHIP_GROUP_HASH` | `h,u32->` | `carriere/uniform.luau`, `missions/shootout.luau`, `renforts/group.luau` |
| `PED::SET_RELATIONSHIP_BETWEEN_GROUPS` | `i32,u32,u32->` | `missions/shootout.luau` |
| `PED::WAS_PED_KNOCKED_OUT` | in a plugin | `controles/downed.luau` |
| `PED::_GET_PED_TOTAL_ARMOUR` | `h->f32` | `carriere/uniform.luau`, `vcpdfr_core/locker.rs` |
| `PED::_IS_PED_A_COP` | `h->b` | `affichage/markers.luau`, `carriere/officer.luau`, `renforts/backup.luau`, `vcpdfr.luau` |
| `PED::_REMOVE_KNOCKED_OUT_STATE` | `h->` | `controles/downed.luau` |
| `PED::_WARP_PED_OUT_OF_VEHICLE` | `h->` | `controles/interactions.luau`, `missions/scene.luau`, `renforts/backup.luau`, `renforts/backup_crew.luau` and 4 more |

## PLAYER

| Function | Signature | Used in |
| --- | --- | --- |
| `PLAYER::CLEAR_PLAYER_WANTED_LEVEL` | `h->` | `carriere/uniform.luau` |
| `PLAYER::GET_MAX_WANTED_LEVEL` | `->i32` | `carriere/uniform.luau`, `militaire/service.luau`, `vcpdfr.luau` |
| `PLAYER::GET_PLAYERS_LAST_VEHICLE` | `->h` | `affichage/markers.luau`, `carriere/locker.luau`, `commandes/partage.luau`, `controles/evidence.luau` and 3 more |
| `PLAYER::GET_PLAYER_WANTED_LEVEL` | `h->i32` | `carriere/uniform.luau` |
| `PLAYER::PLAYER_PED_ID` | `->h` | `vcpdfr.luau` |
| `PLAYER::SET_EVERYONE_IGNORE_PLAYER` | `h,b->` | `carriere/uniform.luau`, `militaire/service.luau` |
| `PLAYER::SET_MAX_WANTED_LEVEL` | `i32->` | `carriere/uniform.luau`, `militaire/service.luau`, `vcpdfr.luau` |
| `PLAYER::SET_PLAYER_WANTED_LEVEL` | `h,i32->` | `carriere/uniform.luau` |
| `PLAYER::SET_POLICE_IGNORE_PLAYER` | `h,b->` | `carriere/officer.luau`, `carriere/uniform.luau` |
| `PLAYER::_CHANGE_PLAYER_TO_PED` | `i32,h,b,b,b->b` | `carriere/officer.luau` |
| `PLAYER::_GET_PLAYER_CHARACTER_HASH` | `i32->u32` | `carriere/uniform.luau`, `radio/voice.luau`, `vcpdfr_gear/game.cpp` |
| `PLAYER::_GET_STORY_CHARACTER_TEMPERAMENT_VALUE` | `u32->f32` | `carriere/uniform.luau` |
| `PLAYER::_SET_STORY_CHARACTER_TEMPERAMENT_VALUE` | `u32,f32->` | `carriere/uniform.luau` |

## STREAMING

| Function | Signature | Used in |
| --- | --- | --- |
| `STREAMING::DOES_ANIM_DICT_EXIST` | `u32->b` | `controles/command.luau`, `controles/escort.luau`, `controles/readiness.luau` |
| `STREAMING::HAS_ANIM_DICT_LOADED` | `u32->b` | `controles/command.luau`, `controles/downed.luau`, `controles/escort.luau`, `controles/readiness.luau` |
| `STREAMING::HAS_MODEL_LOADED` | `u64->b` | `controles/evidence.luau`, `garage/showroom.luau`, `militaire/acteurs.luau`, `missions/scene.luau` and 7 more |
| `STREAMING::REQUEST_ANIM_DICT` | `u32->` | `controles/command.luau`, `controles/downed.luau`, `controles/escort.luau`, `controles/readiness.luau` |
| `STREAMING::REQUEST_COLLISION_AT_COORD` | `v3->` | `missions/scene.luau`, `missions/shootout.luau`, `renforts/backup.luau`, `renforts/roadblock.luau` and 3 more |
| `STREAMING::REQUEST_MODEL` | `u64->` | `controles/evidence.luau`, `garage/showroom.luau`, `militaire/acteurs.luau`, `missions/scene.luau` and 7 more |
| `STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED` | `u64->` | `garage/showroom.luau`, `militaire/acteurs.luau`, `missions/scene.luau`, `missions/shootout.luau` and 6 more |
| `STREAMING::_IS_THIS_MODEL_AN_OBJECT` | `u64->b` | `renforts/roadblock.luau` |

## TASK

| Function | Signature | Used in |
| --- | --- | --- |
| `TASK::CLEAR_PED_TASKS` | `h,b->` | `controles/downed.luau`, `controles/evidence.luau`, `controles/interactions.luau`, `controles/search.luau` and 7 more |
| `TASK::CLEAR_PED_TASKS_IMMEDIATELY` | `h,b,b->` | `carriere/officer.luau`, `controles/command.luau`, `controles/downed.luau`, `militaire/service.luau` and 10 more |
| `TASK::IS_PED_IN_WRITHE` | `h->b` | `missions/shootout.luau` |
| `TASK::PLAY_ENTITY_SCRIPTED_ANIM` | `h,sbuf->` | `controles/command.luau`, `controles/downed.luau`, `controles/escort.luau` |
| `TASK::SET_PED_DESIRED_MOVE_BLEND_RATIO` | `h,f32->` | `suspects/foot.luau` |
| `TASK::STOP_ANIM_TASK` | `h,u32,u32,f32->` | `controles/escort.luau`, `controles/readiness.luau` |
| `TASK::TASK_COMBAT_PED` | `h,h,u32,i32,i32,i32->` | `missions/shootout.luau`, `suspects/armed.luau`, `technique/native.luau`, `technique/plugin_world.luau` |
| `TASK::TASK_ENTER_VEHICLE` | `h,h,i32,i32,f32,i32->` | `missions/scene.luau`, `renforts/backup.luau`, `renforts/backup_crew.luau`, `technique/plugin_world.luau` and 2 more |
| `TASK::TASK_FLEE_PED` | `h,h,i32,u64->` | `suspects/foot.luau`, `technique/plugin_world.luau` |
| `TASK::TASK_GO_TO_ENTITY` | `h,h,i32,f32,f32->` | `controles/interactions.luau`, `missions/scene.luau`, `technique/plugin_world.luau`, `vcpdfr.luau` |
| `TASK::TASK_GO_TO_ENTITY_WHILE_AIMING_AT_ENTITY` | `h,h,h,f32,f32,i32,i32,i32,i32,i32,i32->` | `renforts/braquage.luau` |
| `TASK::TASK_HANDS_UP` | `h,i32,h,i32,i32->` | `controles/command.luau`, `technique/plugin_world.luau` |
| `TASK::TASK_HELI_CHASE` | `h,h,v3->` | `renforts/air_support.luau` |
| `TASK::TASK_LEAVE_ANY_VEHICLE` | `h,i32,i32->` | `controles/command.luau`, `missions/scene.luau`, `renforts/backup_crew.luau`, `renforts/braquage.luau` and 3 more |
| `TASK::TASK_STAND_STILL` | `h,i32->` | `missions/scene.luau`, `renforts/parked_support.luau`, `technique/plugin_world.luau` |
| `TASK::TASK_START_SCENARIO_IN_PLACE_HASH` | `h,u32,i32,b,u32,f32,b->` | `controles/evidence.luau`, `controles/interactions.luau`, `controles/search.luau`, `missions/crime_scene.luau` and 1 more |
| `TASK::TASK_VEHICLE_CHASE` | in a plugin | `vcpdfr_core/backup.rs` |
| `TASK::TASK_VEHICLE_DRIVE_TO_COORD` | `h,h,v3,f32,i32,u64,i32,f32,f32->` | `controles/bord_de_route.luau`, `missions/scene.luau`, `suspects/types.luau`, `vcpdfr.luau` and 2 more |
| `TASK::TASK_VEHICLE_DRIVE_WANDER` | `h,h,f32,u32,b->` | `militaire/missions.luau`, `missions/radar.luau`, `radio/central.luau`, `renforts/backup.luau` and 4 more |
| `TASK::TASK_VEHICLE_MISSION_PED_TARGET` | `h,h,h,i32,f32,u32,f32,f32,b->` | `vcpdfr.luau`, `vcpdfr_core/backup.rs` |

## VEHICLE

| Function | Signature | Used in |
| --- | --- | --- |
| `VEHICLE::BRING_VEHICLE_TO_HALT` | `h,f32,i32,b,b->` | `missions/scene.luau`, `vcpdfr.luau`, `vcpdfr_core/backup.rs`, `vcpdfr_core/yield.rs` |
| `VEHICLE::CONTROL_LANDING_GEAR` | `h,i32->` | `militaire/acteurs.luau`, `militaire/missions.luau`, `militaire/service.luau` |
| `VEHICLE::DOES_VEHICLE_HAVE_WEAPONS` | `h->b` | `militaire/service.luau` |
| `VEHICLE::EXPLODE_VEHICLE` | `h,b,b,h->` | `militaire/armement.luau` |
| `VEHICLE::GET_DRIVER_OF_VEHICLE` | `h->h` | `vcpdfr.luau`, `vcpdfr_core/group.rs` |
| `VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING` | `h->b` | `gyrophares/lights.luau`, `vcpdfr_core/backup.rs` |
| `VEHICLE::GET_VEHICLE_BODY_HEALTH` | `h->f32` | `militaire/armement.luau`, `suspects/types.luau`, `vcpdfr_core/locker.rs` |
| `VEHICLE::GET_VEHICLE_CLASS` | `h->i32` | `suspects/traffic.luau` |
| `VEHICLE::GET_VEHICLE_DOOR_LOCK_STATUS` | `h->i32` | `affichage/markers.luau` |
| `VEHICLE::GET_VEHICLE_ENGINE_HEALTH` | `h->f32` | `militaire/acteurs.luau`, `militaire/armement.luau`, `vcpdfr.luau`, `vcpdfr_core/locker.rs` |
| `VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS` | `h->i32` | `garage/showroom.luau`, `missions/scene.luau` |
| `VEHICLE::GET_VEHICLE_PETROL_TANK_HEALTH` | `h->f32` | `militaire/armement.luau` |
| `VEHICLE::IS_VEHICLE_DRIVEABLE` | `h,b,b->b` | `militaire/acteurs.luau`, `technique/plugin_world.luau`, `vcpdfr.luau` |
| `VEHICLE::IS_VEHICLE_ON_ALL_WHEELS` | `h->b` | `affichage/markers.luau`, `vcpdfr.luau`, `vcpdfr_core/backup.rs` |
| `VEHICLE::IS_VEHICLE_SIREN_AUDIO_ON` | `h->b` | `gyrophares/lights.luau`, `vcpdfr_core/backup.rs` |
| `VEHICLE::IS_VEHICLE_SIREN_ON` | `h->b` | `affichage/markers.luau`, `gyrophares/lights.luau`, `gyrophares/yield.luau`, `missions/scene.luau` and 4 more |
| `VEHICLE::IS_VEHICLE_TYRE_BURST` | `h,i32,b->b` | `renforts/roadblock.luau` |
| `VEHICLE::SET_HELI_BLADES_FULL_SPEED` | `h->` | `militaire/acteurs.luau`, `militaire/service.luau`, `renforts/air_support.luau` |
| `VEHICLE::SET_VEHICLE_DIRT_LEVEL` | in a plugin | `vcpdfr_core/locker.rs` |
| `VEHICLE::SET_VEHICLE_DOORS_LOCKED` | `h,i32->` | `affichage/markers.luau`, `carriere/locker.luau`, `controles/interactions.luau`, `garage/showroom.luau` and 6 more |
| `VEHICLE::SET_VEHICLE_DOOR_OPEN` | `h,i32,b,b->` | `controles/evidence.luau`, `controles/interactions.luau`, `missions/scene.luau` |
| `VEHICLE::SET_VEHICLE_DOOR_SHUT` | `h,i32,b->` | `controles/evidence.luau` |
| `VEHICLE::SET_VEHICLE_ENGINE_HEALTH` | `h,f32->` | `militaire/armement.luau`, `militaire/service.luau`, `missions/scene.luau` |
| `VEHICLE::SET_VEHICLE_ENGINE_ON` | `h,b,b,b->` | `gyrophares/lights.luau`, `militaire/acteurs.luau`, `militaire/service.luau`, `missions/scene.luau` and 7 more |
| `VEHICLE::SET_VEHICLE_FIXED` | `h->` | `militaire/service.luau`, `vcpdfr_core/locker.rs` |
| `VEHICLE::SET_VEHICLE_FORWARD_SPEED` | `h,f32,b->` | `affichage/markers.luau`, `militaire/service.luau`, `renforts/backup.luau`, `vcpdfr.luau` and 1 more |
| `VEHICLE::SET_VEHICLE_HANDBRAKE` | `h,b->` | `missions/scene.luau`, `renforts/backup.luau`, `suspects/suspect.luau`, `vcpdfr.luau` and 1 more |
| `VEHICLE::SET_VEHICLE_HAS_MUTED_SIRENS` | `h,b->` | `gyrophares/lights.luau`, `missions/scene.luau`, `renforts/backup.luau`, `renforts/parked_support.luau` and 1 more |
| `VEHICLE::SET_VEHICLE_KEEP_ENGINE_ON_WHEN_ABANDONED` | `h,b->` | `gyrophares/lights.luau`, `vcpdfr_core/backup.rs` |
| `VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY` | `h,b,i32,b->b` | `garage/showroom.luau`, `missions/scene.luau`, `renforts/parked_support.luau`, `suspects/suspect.luau` and 2 more |
| `VEHICLE::SET_VEHICLE_TYRE_BURST` | `h,i32,b,f32->` | `renforts/roadblock.luau` |
| `VEHICLE::SET_VEHICLE_UNDRIVEABLE` | `h,b->` | `vcpdfr.luau` |
| `VEHICLE::_ADD_MOD_ITEM_TO_VEHICLE` | `h,u32,b->` | `garage/shop.luau`, `garage/showroom.luau`, `militaire/service.luau`, `renforts/backup.luau` and 2 more |
| `VEHICLE::_APPLY_VEHICLE_PRESET_BY_HASH` | `h,u32->` | `garage/showroom.luau`, `renforts/backup.luau`, `renforts/parked_support.luau` |
| `VEHICLE::_GET_CURRENT_MOD_ITEM_IN_SLOT_ON_VEHICLE` | `h,u32->u32` | `garage/shop.luau`, `garage/showroom.luau`, `militaire/service.luau`, `renforts/backup.luau` and 2 more |
| `VEHICLE::_IS_MOD_INSTALLED_ON_VEHICLE` | `h,u32->b` | `garage/shop.luau` |
| `VEHICLE::_REMOVE_MOD_ITEM_FROM_VEHICLE` | `h,u32->` | `garage/shop.luau`, `garage/showroom.luau`, `militaire/service.luau`, `renforts/backup.luau` and 2 more |
| `VEHICLE::_SET_EMERGENCY_VEHICLE_SIREN_STATE` | `h,i32,i32,i32->` | `gyrophares/lights.luau`, `missions/scene.luau`, `vcpdfr_core/backup.rs` |
| `VEHICLE::_SET_MIN_PETROL_LEVEL_FRACTION` | in a plugin | `vcpdfr_core/locker.rs` |
| `VEHICLE::_SET_VEHICLE_SPECIAL_LIGHTS` | `h,b->` | `gyrophares/lights.luau`, `missions/scene.luau`, `renforts/backup.luau`, `renforts/parked_support.luau` and 1 more |

## VISE

| Function | Signature | Used in |
| --- | --- | --- |
| `VISE::_CLEAR_TEXT_LABEL` | `u32->b` | `vcpdfr.luau` |
| `VISE::_CREATE_OBJECT` | `u64,v3,b->i32` | `controles/evidence.luau`, `renforts/roadblock.luau` |
| `VISE::_CREATE_PED` | `u64,v3,f32->i32` | `missions/shootout.luau`, `suspects/suspect.luau`, `technique/native.luau` |
| `VISE::_CREATE_PED_TRACKED` | `u64,v3,f32->u32` | `technique/native.luau` |
| `VISE::_CREATE_RELEASE` | `u32->` | `technique/native.luau` |
| `VISE::_CREATE_RESULT` | `u32->i32,h` | `technique/native.luau` |
| `VISE::_CREATE_VEHICLE` | `u64,v3,f32->i32` | `garage/showroom.luau`, `militaire/acteurs.luau`, `missions/scene.luau`, `renforts/air_support.luau` and 4 more |
| `VISE::_GIVE_ITEM_TO_PED` | `h,u32,i32,i32->i32` | `technique/native.luau` |
| `VISE::_LOAD_OUTFIT_COLLECTION` | `i32->b` | `carriere/uniform.luau` |
| `VISE::_SET_TEXT_LABEL` | `u32,buf->b` | `vcpdfr.luau` |

## WEAPON

| Function | Signature | Used in |
| --- | --- | --- |
| `WEAPON::GET_CURRENT_PED_WEAPON` | `h,buf,i32,b->b` | `carriere/modify.luau`, `controles/readiness.luau` |
| `WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX` | `h,i32->h` | `carriere/modify.luau`, `technique/native.luau` |
| `WEAPON::GET_PED_AMMO_TYPE_FROM_WEAPON` | `h,u32->u32` | `carriere/locker.luau`, `technique/native.luau`, `vcpdfr_core/locker.rs` |
| `WEAPON::HAS_PED_GOT_WEAPON` | `h,u32,i32,b->b` | `technique/native.luau`, `vcpdfr_core/locker.rs` |
| `WEAPON::IS_PED_ARMED` | `h,i32->b` | `controles/command.luau`, `controles/escort.luau`, `controles/readiness.luau` |
| `WEAPON::IS_PED_CARRYING_WEAPON` | `h,u32->b` | `technique/native.luau`, `vcpdfr_core/locker.rs` |
| `WEAPON::SET_CURRENT_PED_WEAPON` | `h,u32,b,i32,b,b,i32->` | `controles/command.luau`, `controles/downed.luau`, `technique/native.luau` |
| `WEAPON::SET_PED_AMMO_BY_TYPE` | `h,u32,i32,u32->` | `carriere/locker.luau`, `technique/native.luau`, `vcpdfr_core/locker.rs` |
| `WEAPON::_GET_DEFAULT_UNARMED_WEAPON_HASH` | `h->u32` | `controles/command.luau` |
| `WEAPON::_GET_PROJECTILE_LAUNCHED_BY_PED` | `h->h` | `militaire/armement.luau` |
| `WEAPON::_REFILL_AMMO_IN_CURRENT_PED_WEAPON` | `h->b` | `carriere/locker.luau`, `vcpdfr.luau`, `vcpdfr_core/locker.rs` |
| `WEAPON::_REMOVE_ALL_PED_AMMO` | `h->` | `carriere/locker.luau`, `vcpdfr_core/locker.rs` |
| `WEAPON::_REMOVE_ALL_PED_WEAPONS_OF_CATEGORY` | `h,i32,u32->` | `carriere/locker.luau`, `vcpdfr_core/locker.rs` |
