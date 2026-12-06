/*
 * Author: Moony
 * Opens a dialog to create or update a Base Medic on the unit under the Zeus cursor.
 *
 * Arguments:
 * 0: Module position <ARRAY>
 * 1: Object under cursor <OBJECT>
 *
 * Return Value:
 * None
 *
 * Example:
 * [position player, cursorObject] call mmm_modules_fnc_baseMedicZeus
 *
 * Public: No
 */
#include "\z\mmm\addons\modules\script_component.hpp"

params [
	["_position", [], [[]]],
	["_objectUnderCursor", objNull, [objNull]]
];

#include "..\checks\fn_notNullUnit.hpp"
#include "..\checks\fn_placeOnUnit.hpp"
#include "..\checks\fn_isAlive.hpp"

private _mode = _objectUnderCursor getVariable [QGVAR(baseMedicTreatmentMode), 0];
private _modeNames = ["Full Heal", "Full Treatment"];

[
	"Base Medic",
	[
		[
			"COMBO",
			["Treatment Mode", "Full Heal restores the patient completely. Full Treatment treats wounds and fractures without resetting vitals or waking the patient."],
			[[0, 1], _modeNames, parseNumber (_mode isEqualTo 1)],
			false
		]
	],
	{
		params ["_dialogValues", "_objectUnderCursor"];
		#include "..\checks\fn_isAlive.hpp"

		_dialogValues params ["_mode"];
		[QGVAR(baseMedicSetMode), [_objectUnderCursor, _mode]] call CBA_fnc_serverEvent;
		private _modeName = ["Full Heal", "Full Treatment"] select (_mode isEqualTo 1);
		[objNull, format ["BASE MEDIC: %1", _modeName]] call BIS_fnc_showCuratorFeedbackMessage;
	},
	{},
	_objectUnderCursor
] call zen_dialog_fnc_create;
