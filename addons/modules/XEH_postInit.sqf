#include "script_component.hpp"

/*
 * Author: Moony
 * Applies animation module compatibility and registers client-side MHQ respawn cleanup.
 */

if (!is3DEN && {isClass (configFile >> "CfgPatches" >> "WBK_Civies")}) then {
    // CBA runs this before unit InitPost handlers, where WBK installs civilian behaviour.
    private _animationModules = entities [[QGVAR(animation), QGVAR(playMoveAnimation), QGVAR(ambientAnimationMP)], [], false, false];
    {
        {
            if (local _x && {_x isKindOf "CAManBase"} && {!(_x getVariable ["WBK_DisableCivBehaviour", false])}) then {
                _x setVariable ["WBK_DisableCivBehaviour", true, true];

                if (missionNamespace getVariable [QGVAR(debugLogging), false]) then {
                    diag_log format ["[%1] Disabled WBK civilian behaviour for animation target %2", QADDON, _x];
                };
            };
        } forEach synchronizedObjects _x;
    } forEach _animationModules;
};

if (!hasInterface) exitWith {};

addMissionEventHandler ["EntityRespawned", {
    params ["_newEntity"];

    if (_newEntity isEqualTo player) then {
        [_newEntity] spawn EFUNC(modules,mobileHQHandleRespawn);
    };
}];
