/*
 * Author: Moony
 * Registers Base Medic actions or updates the mode of an existing medic.
 * Must run on the server.
 *
 * Arguments:
 * 0: Base Medic target <OBJECT>
 * 1: Full Heal self action title <STRING, default: "Heal me">
 * 2: Full Heal area action title <STRING, default: "Heal everyone">
 * 3: Additional addAction condition <STRING, default: "true">
 * 4: Treatment mode (0 = Full Heal, 1 = Full Treatment, -1 = leave unchanged) <NUMBER, default: -1>
 *
 * Return Value:
 * None
 *
 * Example:
 * [basemedic, "Heal me", "Heal everyone", "true", 1] call mmm_modules_fnc_baseMedic
 *
 * Public: No
 */

#include "\z\mmm\addons\modules\script_component.hpp"

params [
	["_medic", objNull, [objNull]],
	["_text", "Heal me", [""]],
	["_text2", "Heal everyone", [""]],
	["_condition", "true", [""]],
	["_requestedMode", -1, [0]]
];

if (!isServer || {isNull _medic}) exitWith {};

if (_requestedMode in [0, 1]) then {
	_medic setVariable [QGVAR(baseMedicTreatmentMode), _requestedMode, true];
	if (missionNamespace getVariable [QGVAR(debugLogging), false]) then {
		diag_log format ["[%1] Base Medic mode on %2 set to %3", QADDON, _medic, _requestedMode];
	};
};

if (_medic getVariable [QGVAR(baseMedic), false]) exitWith {};

private _actionCondition = format [
	"(_this distance _target < (missionNamespace getVariable ['%2', 3])) && {%1} && {!(_target isKindOf 'CAManBase') || {[_target] call ace_common_fnc_isAwake}}",
	_condition,
	QGVAR(baseMedicActionDistance)
];

// Register each label once. The synchronized mode selects which pair is visible, including for JIP.
{
	_x params ["_mode", "_selfTitle", "_areaTitle"];
	{
		private _isArea = _forEachIndex == 1;
		[
			_medic,
			[
				format ["<img size='1' shadow='1' image='\a3\ui_f\data\igui\cfg\Actions\heal_ca.paa'/> %1", _x],
				{
					params ["_target", "_caller", "", "_arguments"];
					_arguments params ["_mode", "_isArea"];

					if ((_target getVariable [QGVAR(baseMedicTreatmentMode), 0]) isNotEqualTo _mode) exitWith {};

					private _isTreatment = _mode == 1;
					if (!_isArea) exitWith {
						if (_isTreatment) then {
							[_caller, _target] call EFUNC(modules,baseMedicTreatLocal);
							["mmm_notification_treated", ["Your injuries were treated."]] call BIS_fnc_showNotification;
						} else {
							[_caller] call ace_medical_treatment_fnc_fullHealLocal;
							["mmm_notification_healed", []] call BIS_fnc_showNotification;
						};
					};

					private _radius = missionNamespace getVariable [QGVAR(baseMedicHealRadius), 10];
					private _patients = (_target nearEntities ["CAManBase", _radius]) select {alive _x};
					private _otherPlayers = allPlayers select {_x in _patients && {_x isNotEqualTo _caller}};

					if (_isTreatment) then {
						{
							[QGVAR(baseMedicTreatPatient), [_x, _target], _x] call CBA_fnc_targetEvent;
						} forEach _patients;
						["mmm_notification_treated", ["Nearby patients received treatment."]] call BIS_fnc_showNotification;
						if (_otherPlayers isNotEqualTo []) then {
							["mmm_notification_treated", ["A teammate arranged treatment for your injuries."]] remoteExecCall ["BIS_fnc_showNotification", _otherPlayers];
						};
					} else {
						{
							[_x] remoteExecCall ["ace_medical_treatment_fnc_fullHealLocal", _x];
						} forEach _patients;
						["mmm_notification_sombodyhealed", []] call BIS_fnc_showNotification;
						if (_otherPlayers isNotEqualTo []) then {
							["mmm_notification_healedbysomeone", []] remoteExecCall ["BIS_fnc_showNotification", _otherPlayers];
						};
					};
				},
				[_mode, _isArea],
				[9, 8.5] select _isArea,
				false,
				true,
				"",
				format ["(_target getVariable ['%1', 0]) isEqualTo %2 && {%3}", QGVAR(baseMedicTreatmentMode), _mode, _actionCondition]
			]
		] remoteExec ["addAction", 0, true];
	} forEach [_selfTitle, _areaTitle];
} forEach [
	[0, _text, _text2],
	[1, "Treat me", "Treat everyone"]
];

[_medic, "mmm_Medic"] remoteExecCall ["BIS_fnc_setUnitInsignia", 0, true];
_medic setVariable [QGVAR(baseMedic), true, true];
