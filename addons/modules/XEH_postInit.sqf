#include "script_component.hpp"

/*
 * Author: Moony
 * Applies animation compatibility and registers Base Medic and MHQ runtime handlers.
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

[QGVAR(baseMedicTreatPatient), EFUNC(modules,baseMedicTreatLocal)] call CBA_fnc_addEventHandler;

if (isServer) then {
    [QGVAR(baseMedicSetMode), {
        params [["_medic", objNull, [objNull]], ["_mode", 0, [0]]];
        if (alive _medic && {_medic isKindOf "CAManBase"} && {_mode in [0, 1]}) then {
            [_medic, "Heal me", "Heal everyone", "true", _mode] call EFUNC(modules,baseMedic);
        };
    }] call CBA_fnc_addEventHandler;
};

if (!hasInterface) exitWith {};

addMissionEventHandler ["EntityRespawned", {
    params ["_newEntity"];

    if (_newEntity isEqualTo player) then {
        [_newEntity] spawn EFUNC(modules,mobileHQHandleRespawn);
    };
}];
