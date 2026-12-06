/*
 * Author: Moony
 * Treats ACE wounds, fractures, and supported KAT chest injuries without a full heal.
 * Runs on the machine that owns the patient.
 *
 * Arguments:
 * 0: Patient <OBJECT>
 * 1: Base Medic <OBJECT>
 *
 * Return Value:
 * None
 *
 * Public: No
 */

#include "\z\mmm\addons\modules\script_component.hpp"

params [
	["_patient", objNull, [objNull]],
	["_medic", objNull, [objNull]]
];

if (!(alive _patient) || {!local _patient} || {!(_patient isKindOf "CAManBase")}) exitWith {};

private _openWounds = _patient getVariable ["ace_medical_openWounds", createHashMap];
private _bandagedWounds = _patient getVariable ["ace_medical_bandagedWounds", createHashMap];
private _bodyParts = ["head", "body", "leftarm", "rightarm", "leftleg", "rightleg"];
private _clearTrauma = missionNamespace getVariable ["ace_medical_treatment_clearTrauma", 0];
private _bandagedCount = 0;
private _stitchedCount = 0;
private _sealedChest = false;

if (!isNil "kat_breathing_fnc_treatmentAdvanced_chestSealLocal") then {
	private _tension = _patient getVariable ["kat_breathing_tensionpneumothorax", false];
	private _hemo = _patient getVariable ["kat_breathing_hemopneumothorax", false];
	if (
		_tension || _hemo
		|| {_patient getVariable ["kat_breathing_pneumothorax", 0] > 0}
		|| {_patient getVariable ["kat_breathing_deepPenetratingInjury", false]}
	) then {
		[_medic, _patient] call kat_breathing_fnc_treatmentAdvanced_chestSealLocal;
		[_patient, "kat_chestSeal"] call ace_medical_treatment_fnc_addToTriageCard;
		_sealedChest = true;

		// In KAT a seal alone does not resolve tension or hemopneumothorax.
		if (_tension && {!isNil "kat_breathing_fnc_treatmentAdvanced_tensionpneumothoraxLocal"}) then {
			[_medic, _patient] call kat_breathing_fnc_treatmentAdvanced_tensionpneumothoraxLocal;
		};
		if (_hemo && {!isNil "kat_breathing_fnc_treatmentAdvanced_hemopneumothoraxLocal"}) then {
			[_medic, _patient] call kat_breathing_fnc_treatmentAdvanced_hemopneumothoraxLocal;
		};
	};
};

// Bandage everything in one pass, without scheduling new wound-reopening timers.
{
	private _part = _x;
	private _treatedDamage = 0;
	{
		_x params ["", "_amount", "", "_damage"];
		if (_amount > 0) then {
			(_bandagedWounds getOrDefault [_part, [], true]) pushBack (+_x);
			_treatedDamage = _treatedDamage + _amount * _damage;
			_bandagedCount = _bandagedCount + 1;
			// ACE's existing reopening timers refer to open wounds by index.
			_x set [1, 0];
		};
	} forEach (_openWounds getOrDefault [_part, []]);
	if (_clearTrauma isEqualTo 2 && {_treatedDamage > 0}) then {
		[_patient, _part, -_treatedDamage] call ace_medical_treatment_fnc_addTrauma;
	};
} forEach _bodyParts;

if (_bandagedCount > 0) then {
	_patient setVariable ["ace_medical_openWounds", _openWounds, true];
	_patient setVariable ["ace_medical_bandagedWounds", _bandagedWounds, true];
};

{
	private _part = _x;
	for "_i" from 1 to count _y do {
		if ([_patient, _part] call ace_medical_treatment_fnc_stitchWound) then {
			_stitchedCount = _stitchedCount + 1;
		};
	};
} forEach _bandagedWounds;

private _aceFractures = +(_patient getVariable ["ace_medical_fractures", [0, 0, 0, 0, 0, 0]]);
private _hasKatSurgery = isClass (configFile >> "CfgPatches" >> "kat_surgery");
private _katAdvancedFractures = _hasKatSurgery && {missionNamespace getVariable ["kat_surgery_enable_fracture", false]};
private _katFractures = +(_patient getVariable ["kat_surgery_fractures", [0, 0, 0, 0, 0, 0]]);
private _splintParts = [];
private _reducedCount = 0;
private _hadOpenReduction = false;

for "_index" from 2 to 5 do {
	private _aceFracture = _aceFractures param [_index, 0];
	private _katFracture = _katFractures param [_index, 0];
	if (_hasKatSurgery && {_katFracture > 0 || {_katAdvancedFractures && {_aceFracture == 1}}}) then {
		// Finish KAT's reduction without its pain, sedation, or failure effects.
		_aceFractures set [_index, 0];
		_katFractures set [_index, 0];
		_reducedCount = _reducedCount + 1;
		// KAT uses fractional stages after opening a complex fracture for surgery.
		_hadOpenReduction = _hadOpenReduction || {_katFracture >= 2 && {_katFracture != floor _katFracture}};
	} else {
		if (_aceFracture == 1) then {
			_splintParts pushBack (_bodyParts select _index);
		};
	};
};

if (_reducedCount > 0) then {
	_patient setVariable ["kat_surgery_fractures", _katFractures, true];
	_patient setVariable ["ace_medical_fractures", _aceFractures, true];
	[_patient, "blockSprint", "ace_medical_fracture", false] call ace_common_fnc_statusEffect_set;
	if (_hadOpenReduction) then {
		// Match KAT's successful surgery cleanup only when surgery had disabled dragging.
		[_patient, true] call ace_dragging_fnc_setCarryable;
		[_patient, true] call ace_dragging_fnc_setDraggable;
	};
};

private _splintProvider = [_patient, _medic] select (_medic isKindOf "CAManBase");
{
	[_splintProvider, _patient, _x] call ace_medical_treatment_fnc_splintLocal;
} forEach _splintParts;

private _treatedWounds = _bandagedCount > 0 || {_stitchedCount > 0};
if (_treatedWounds) then {
	[_patient] call ace_medical_status_fnc_updateWoundBloodLoss;
};
if (_treatedWounds || {_reducedCount > 0}) then {
	[_patient] call ace_medical_engine_fnc_updateDamageEffects;
};
if (_treatedWounds || {_reducedCount > 0} || {_splintParts isNotEqualTo []}) then {
	private _nearPlayers = (_patient nearEntities ["CAManBase", 6]) select {isPlayer _x};
	["ace_interact_menu_clearConditionCaches", [], _nearPlayers] call CBA_fnc_targetEvent;
};

if (missionNamespace getVariable [QGVAR(debugLogging), false]) then {
	diag_log format ["[%1] Base Medic treated %2: bandaged=%3, stitched=%4, chestSeal=%5, splinted=%6, reduced=%7", QADDON, _patient, _bandagedCount, _stitchedCount, _sealedChest, count _splintParts, _reducedCount];
};
