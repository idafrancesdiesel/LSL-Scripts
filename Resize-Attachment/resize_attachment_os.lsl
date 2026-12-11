// Avatar attachment Resizer, Positioner & Rotator (Single-Prim & Linkset Ready)
// Features: Root-Aligned XYZ Scaling, Linkset Data Save/Restore, Batched Updates, Pos/Rot Nudging
//Ida Diesel 2026
//Please do not remove this header

integer gChannel;
integer gListenHandle;

float gStep = 0.05;         // Default scale step: 5%
string gAxis = "XYZ";       // Default scale axis
float gPosStep = 0.005;     // Default position step: 5mm (0.005m)
float gRotStep = 2.0;       // Default rotation step: 2 degrees

vector gScale = <1.0, 1.0, 1.0>; // Cumulative scale relative to "orig" snapshot

float MIN_SIZE = 0.01;
float MAX_SIZE = 64.0;

// CHANGED: in-memory replacement for Linkset Data (not available in OpenSim / Avatar Life)
list gLSDKeys = [];
list gLSDVals = [];

LSDWrite(string k, string v)
{
    integer idx = llListFindList(gLSDKeys, [k]);
    if (idx == -1)
    {
        gLSDKeys += [k];
        gLSDVals += [v];
    }
    else
    {
        gLSDVals = llListReplaceList(gLSDVals, [v], idx, idx);
    }
}

string LSDRead(string k)
{
    integer idx = llListFindList(gLSDKeys, [k]);
    if (idx == -1) return "";
    return llList2String(gLSDVals, idx);
}

LSDReset()
{
    gLSDKeys = [];
    gLSDVals = [];
}

integer IsOutOfBounds(vector s)
{
    return (s.x < MIN_SIZE || s.x > MAX_SIZE ||
            s.y < MIN_SIZE || s.y > MAX_SIZE ||
            s.z < MIN_SIZE || s.z > MAX_SIZE);
}

string FormatFloat2(float val)
{
    string s = (string)((float)llRound(val * 100.0) / 100.0);
    integer dot = llSubStringIndex(s, ".");
    if (dot == -1) return s + ".00";
    return llGetSubString(s, 0, dot + 2);
}

string FormatVector2(vector v)
{
    return "<" + FormatFloat2(v.x) + ", " + FormatFloat2(v.y) + ", " + FormatFloat2(v.z) + ">";
}

// Saves current size, local positions, scale multiplier, and attachment pos/rot to Linkset Data
SaveStateToLSD(string prefix)
{
    integer count = llGetNumberOfPrims();
    LSDWrite(prefix + "_count", (string)count);  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
    LSDWrite(prefix + "_rootPos", (string)llGetLocalPos());  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
    LSDWrite(prefix + "_rootRot", (string)llGetLocalRot());  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
    LSDWrite(prefix + "_scale", (string)gScale);  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
    
    integer i;
    for (i = 1; i <= count; i++)
    {
        list p = llGetLinkPrimitiveParams(i, [PRIM_SIZE, PRIM_POS_LOCAL, PRIM_ROT_LOCAL]);
        LSDWrite(prefix + "_s_" + (string)i, (string)llList2Vector(p, 0));  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
        LSDWrite(prefix + "_p_" + (string)i, (string)llList2Vector(p, 1));  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
        LSDWrite(prefix + "_r_" + (string)i, (string)llList2Rot(p, 2));  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
    }
}

integer HasSavedState(string prefix)
{
    return (LSDRead(prefix + "_count") != "");  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
}

// Recalculates cumulative gScale by comparing current or saved root size against "orig"
vector ComputeScaleFromOrig(string prefix)
{
    vector origRoot = (vector)LSDRead("orig_s_1");  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
    vector targetRoot = (vector)LSDRead(prefix + "_s_1");  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
    if (origRoot.x == 0.0 || origRoot.y == 0.0 || origRoot.z == 0.0 || targetRoot == ZERO_VECTOR)
    {
        return <1.0, 1.0, 1.0>;
    }
    return <targetRoot.x / origRoot.x, targetRoot.y / origRoot.y, targetRoot.z / origRoot.z>;
}

RestoreStateFromLSD(string prefix)
{
    if (!HasSavedState(prefix))
    {
        llOwnerSay("No saved settings found for [" + prefix + "].");
        return;
    }
    
    integer count = llGetNumberOfPrims();
    list batch = [];
    integer i;
    for (i = 1; i <= count; i++)
    {
        string sStr = LSDRead(prefix + "_s_" + (string)i);  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
        string pStr = LSDRead(prefix + "_p_" + (string)i);  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
        string rStr = LSDRead(prefix + "_r_" + (string)i);  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
        
        if (sStr != "")
        {
            if (i == 1)
            {
                batch += [PRIM_SIZE, (vector)sStr];
                if (llGetAttached() != 0)
                {
                    batch += [
                        PRIM_POSITION, (vector)LSDRead(prefix + "_rootPos"),  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
                        PRIM_ROTATION, (rotation)LSDRead(prefix + "_rootRot")  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
                    ];
                }
            }
            else
            {
                batch += [
                    PRIM_LINK_TARGET, i,
                    PRIM_SIZE, (vector)sStr,
                    PRIM_POS_LOCAL, (vector)pStr,
                    PRIM_ROT_LOCAL, (rotation)rStr
                ];
            }
        }
    }
    if (llGetListLength(batch) > 0)
    {
        llSetLinkPrimitiveParamsFast(1, batch);
    }
    
    if (prefix == "orig")
    {
        gScale = <1.0, 1.0, 1.0>;
    }
    else
    {
        string savedScaleStr = LSDRead(prefix + "_scale");  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
        if (savedScaleStr != "") gScale = (vector)savedScaleStr;
        else gScale = ComputeScaleFromOrig(prefix);
    }
}

// Applies exact target cumulative scale directly from the "orig" Linkset Data snapshot (zero drift)
integer ApplyCumulativeScale(vector targetScale)
{
    if (!HasSavedState("orig"))
    {
        SaveStateToLSD("orig");
    }
    
    if (targetScale.x <= 0.0 || targetScale.y <= 0.0 || targetScale.z <= 0.0)
    {
        llOwnerSay("Scale limit reached.");
        return FALSE;
    }
    
    integer count = llGetNumberOfPrims();
    list batch = [];
    integer i;
    
    for (i = 1; i <= count; i++)
    {
        vector origSize = (vector)LSDRead("orig_s_" + (string)i);  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
        vector origPos  = (vector)LSDRead("orig_p_" + (string)i);  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
        rotation origRot = (rotation)LSDRead("orig_r_" + (string)i);  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
        
        if (origSize == ZERO_VECTOR)
        {
            list params = llGetLinkPrimitiveParams(i, [PRIM_SIZE, PRIM_POS_LOCAL, PRIM_ROT_LOCAL]);
            origSize = llList2Vector(params, 0);
            origPos  = llList2Vector(params, 1);
            origRot  = llList2Rot(params, 2);
        }
        
        if (i == 1)
        {
            vector nextRootSize = <origSize.x * targetScale.x, origSize.y * targetScale.y, origSize.z * targetScale.z>;
            if (IsOutOfBounds(nextRootSize))
            {
                llOwnerSay("Scale limit reached (" + (string)MIN_SIZE + "m - " + (string)MAX_SIZE + "m).");
                return FALSE;
            }
            batch += [PRIM_SIZE, nextRootSize];
        }
        else
        {
            // Map root cumulative scale onto the child prim's original local orientation
            vector xAxis = <1.0, 0.0, 0.0> / origRot;
            vector yAxis = <0.0, 1.0, 0.0> / origRot;
            vector zAxis = <0.0, 0.0, 1.0> / origRot;
            
            float sx = llVecMag(<xAxis.x * targetScale.x, xAxis.y * targetScale.y, xAxis.z * targetScale.z>);
            float sy = llVecMag(<yAxis.x * targetScale.x, yAxis.y * targetScale.y, yAxis.z * targetScale.z>);
            float sz = llVecMag(<zAxis.x * targetScale.x, zAxis.y * targetScale.y, zAxis.z * targetScale.z>);
            
            vector nextSize = <origSize.x * sx, origSize.y * sy, origSize.z * sz>;
            if (IsOutOfBounds(nextSize))
            {
                llOwnerSay("Scale limit reached on child prim (" + (string)MIN_SIZE + "m - " + (string)MAX_SIZE + "m).");
                return FALSE;
            }
            
            vector nextPos = <origPos.x * targetScale.x, origPos.y * targetScale.y, origPos.z * targetScale.z>;
            
            batch += [
                PRIM_LINK_TARGET, i,
                PRIM_SIZE, nextSize,
                PRIM_POS_LOCAL, nextPos
            ];
        }
    }
    
    llSetLinkPrimitiveParamsFast(1, batch);
    gScale = targetScale;
    LSDWrite("cur_scale", (string)gScale);  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
    return TRUE;
}

ShowMainMenu(key id)
{
    llListenRemove(gListenHandle);
    gChannel = -100000 - (integer)llFrand(900000);
    gListenHandle = llListen(gChannel, "", id, "");
    llSetTimerEvent(120.0);
    
    string pct = (string)llRound(gStep * 100) + "%";
    string savedStatus = "None";
    if (HasSavedState("user")) savedStatus = "Saved";
    
    string info = "Resize Attachment v2.2 (Prims: " + (string)llGetNumberOfPrims() + ")\n"  // CHANGED: literal line break in string replaced with \n escape
                + "Axis: [" + gAxis + "] | Step: [" + pct + "] | Settings: [" + savedStatus + "]\n"  // CHANGED: literal line break in string replaced with \n escape
                + "Scale: " + FormatVector2(gScale) + " | Size: " + FormatVector2(llGetScale());
    
    list buttons = [
        "1%", "5%", "10%",
        "25%", "Save / Load", "Delete",
        "Axis: " + gAxis, "Position", "Rotation",
        "Shrink", "Grow", "Close"
    ];
    
    llDialog(id, info, buttons, gChannel);
}

ShowAxisMenu(key id)
{
    llListenRemove(gListenHandle);
    gChannel = -100000 - (integer)llFrand(900000);
    gListenHandle = llListen(gChannel, "", id, "");
    llSetTimerEvent(120.0);
    
    list buttons = [
        "X", "Y", "Z",
        "XY", "XZ", "YZ",
        "XYZ", "Back", "Close"
    ];
    
    llDialog(id, "Select Root-Aligned Axis/Axes to Resize:\n(X = Width, Y = Depth, Z = Height)", buttons, gChannel);  // CHANGED: literal line break in string replaced with \n escape
}

ShowPosMenu(key id)
{
    llListenRemove(gListenHandle);
    gChannel = -100000 - (integer)llFrand(900000);
    gListenHandle = llListen(gChannel, "", id, "");
    llSetTimerEvent(120.0);
    
    string mm = (string)llRound(gPosStep * 1000) + "mm";
    string info = "Position Nudger (Step: " + mm + ")\n"  // CHANGED: literal line break in string replaced with \n escape
                + "Local Pos: " + (string)llGetLocalPos();
    
    list buttons = [
        "1mm", "5mm", "20mm",
        "X-", "Y-", "Z-",
        "X+", "Y+", "Z+",
        "Back", "Close"
    ];
    
    llDialog(id, info, buttons, gChannel);
}

ShowRotMenu(key id)
{
    llListenRemove(gListenHandle);
    gChannel = -100000 - (integer)llFrand(900000);
    gListenHandle = llListen(gChannel, "", id, "");
    llSetTimerEvent(120.0);
    
    string deg = (string)llRound(gRotStep) + " deg";
    string info = "Rotation Nudger (Step: " + deg + ")\n"  // CHANGED: literal line break in string replaced with \n escape
                + "Tilt or turn your attachment on its local axes:";
    
    list buttons = [
        "1 deg", "5 deg", "15 deg",
        "Rot X-", "Rot Y-", "Rot Z-",
        "Rot X+", "Rot Y+", "Rot Z+",
        "Back", "Close"
    ];
    
    llDialog(id, info, buttons, gChannel);
}

ShowSaveLoadMenu(key id)
{
    llListenRemove(gListenHandle);
    gChannel = -100000 - (integer)llFrand(900000);
    gListenHandle = llListen(gChannel, "", id, "");
    llSetTimerEvent(120.0);
    
    string info = "Save & Restore (Persistent Linkset Data)\n"  // CHANGED: literal line break in string replaced with \n escape
                + "- Save Settings: Stores your current fit.\n"  // CHANGED: literal line break in string replaced with \n escape
                + "- Restore Settings: Snaps back to your saved fit.\n"  // CHANGED: literal line break in string replaced with \n escape
                + "- Reset Axis Size: Resets selected [" + gAxis + "] axis/axes to 1.00.\n"  // CHANGED: literal line break in string replaced with \n escape
                + "- Reset Original: Restores initial factory size, pos & rot.";
    
    list buttons = [
        "Save Settings", "Restore Settings", "Reset Axis Size",
        "Reset Original", "Back", "Close"
    ];
    
    llDialog(id, info, buttons, gChannel);
}

ShowDeleteConfirm(key id)
{
    llListenRemove(gListenHandle);
    gChannel = -100000 - (integer)llFrand(900000);
    gListenHandle = llListen(gChannel, "", id, "");
    llSetTimerEvent(120.0);
    
    string info = "Permanently delete the resizer script?\n\n"  // CHANGED: literal line break in string replaced with \n escape
                + "(Your attachment keeps its current size, position, and rotation, and becomes 100% script-free.)";
    
    list buttons = [
        "Yes, Delete", "No, Cancel"
    ];
    
    llDialog(id, info, buttons, gChannel);
}

// Steps cumulative scale multiplier and applies directly from "orig" snapshot
ApplyResize(float direction)
{
    float delta = gStep * direction;
    vector targetScale = gScale;
    
    if (llSubStringIndex(gAxis, "X") != -1) targetScale.x += delta;
    if (llSubStringIndex(gAxis, "Y") != -1) targetScale.y += delta;
    if (llSubStringIndex(gAxis, "Z") != -1) targetScale.z += delta;
    
    // Round to 4 decimal places to prevent floating-point residue from repeated clicks
    targetScale.x = (float)llRound(targetScale.x * 10000.0) / 10000.0;
    targetScale.y = (float)llRound(targetScale.y * 10000.0) / 10000.0;
    targetScale.z = (float)llRound(targetScale.z * 10000.0) / 10000.0;
    
    ApplyCumulativeScale(targetScale);
}

// Resets only the currently selected axis/axes back to 1.00 relative to "orig"
ResetSelectedAxesSize()
{
    vector targetScale = gScale;
    if (llSubStringIndex(gAxis, "X") != -1) targetScale.x = 1.0;
    if (llSubStringIndex(gAxis, "Y") != -1) targetScale.y = 1.0;
    if (llSubStringIndex(gAxis, "Z") != -1) targetScale.z = 1.0;
    
    if (ApplyCumulativeScale(targetScale))
    {
        llOwnerSay("Reset [" + gAxis + "] axis/axes to original size (1.00).");
    }
}

ApplyNudge(vector offset)
{
    vector currentPos = llGetLocalPos();
    llSetLinkPrimitiveParamsFast(LINK_ROOT, [PRIM_POSITION, currentPos + (offset * gPosStep)]);
}

ApplyRotate(vector axisDeg)
{
    rotation delta = llEuler2Rot(axisDeg * gRotStep * DEG_TO_RAD);
    rotation currentRot = llGetLocalRot();
    llSetLinkPrimitiveParamsFast(LINK_ROOT, [PRIM_ROTATION, delta * currentRot]);
}

default
{
    state_entry()
    {
        if (!HasSavedState("orig"))
        {
            gScale = <1.0, 1.0, 1.0>;
            SaveStateToLSD("orig");
        }
        else
        {
            string curScaleStr = LSDRead("cur_scale");  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
            if (curScaleStr != "")
            {
                gScale = (vector)curScaleStr;
            }
            else
            {
                vector origRoot = (vector)LSDRead("orig_s_1");  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
                vector curRoot  = llGetScale();
                if (origRoot.x > 0.0 && origRoot.y > 0.0 && origRoot.z > 0.0)
                {
                    gScale = <
                        (float)llRound((curRoot.x / origRoot.x) * 10000.0) / 10000.0,
                        (float)llRound((curRoot.y / origRoot.y) * 10000.0) / 10000.0,
                        (float)llRound((curRoot.z / origRoot.z) * 10000.0) / 10000.0
                    >;
                }
            }
        }
    }

    touch_start(integer total_number)
    {
        key toucher = llDetectedKey(0);
        if (toucher == llGetOwner())
        {
            ShowMainMenu(toucher);
        }
    }

    listen(integer channel, string name, key id, string msg)
    {
        if (id != llGetOwner()) return;
        
        if (msg == "Close")
        {
            llListenRemove(gListenHandle);
            llSetTimerEvent(0.0);
        }
        else if (msg == "Back" || msg == "No, Cancel")
        {
            ShowMainMenu(id);
        }
        else if (msg == "Delete")
        {
            ShowDeleteConfirm(id);
        }
        else if (msg == "Yes, Delete")
        {
            LSDReset();  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
            llOwnerSay("Resizer script and temporary data deleted.");
            llRemoveInventory(llGetScriptName());
        }
        
        // Save / Load Menu
        else if (msg == "Save / Load")
        {
            ShowSaveLoadMenu(id);
        }
        else if (msg == "Save Settings")
        {
            SaveStateToLSD("user");
            llOwnerSay("Settings saved!");
            ShowSaveLoadMenu(id);
        }
        else if (msg == "Restore Settings")
        {
            RestoreStateFromLSD("user");
            LSDWrite("cur_scale", (string)gScale);  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
            ShowSaveLoadMenu(id);
        }
        else if (msg == "Reset Axis Size")
        {
            ResetSelectedAxesSize();
            ShowSaveLoadMenu(id);
        }
        else if (msg == "Reset Original")
        {
            RestoreStateFromLSD("orig");
            LSDWrite("cur_scale", (string)gScale);  // CHANGED: llLinksetData* replaced with in-memory store (OpenSim)
            ShowSaveLoadMenu(id);
        }
        
        // Scale Menu Controls
        else if (msg == "1%")  { gStep = 0.01; ShowMainMenu(id); }
        else if (msg == "5%")  { gStep = 0.05; ShowMainMenu(id); }
        else if (msg == "10%") { gStep = 0.10; ShowMainMenu(id); }
        else if (msg == "25%") { gStep = 0.25; ShowMainMenu(id); }
        else if (llSubStringIndex(msg, "Axis:") == 0)
        {
            ShowAxisMenu(id);
        }
        else if (msg == "X" || msg == "Y" || msg == "Z" || 
                 msg == "XY" || msg == "XZ" || msg == "YZ" || msg == "XYZ")
        {
            gAxis = msg;
            ShowMainMenu(id);
        }
        else if (msg == "Grow")
        {
            ApplyResize(1.0);
            ShowMainMenu(id);
        }
        else if (msg == "Shrink")
        {
            ApplyResize(-1.0);
            ShowMainMenu(id);
        }
        
        // Position Menu Controls
        else if (msg == "Position")
        {
            ShowPosMenu(id);
        }
        else if (msg == "1mm")  { gPosStep = 0.001; ShowPosMenu(id); }
        else if (msg == "5mm")  { gPosStep = 0.005; ShowPosMenu(id); }
        else if (msg == "20mm") { gPosStep = 0.020; ShowPosMenu(id); }
        else if (msg == "X+") { ApplyNudge(<1, 0, 0>); ShowPosMenu(id); }
        else if (msg == "X-") { ApplyNudge(<-1, 0, 0>); ShowPosMenu(id); }
        else if (msg == "Y+") { ApplyNudge(<0, 1, 0>); ShowPosMenu(id); }
        else if (msg == "Y-") { ApplyNudge(<0, -1, 0>); ShowPosMenu(id); }
        else if (msg == "Z+") { ApplyNudge(<0, 0, 1>); ShowPosMenu(id); }
        else if (msg == "Z-") { ApplyNudge(<0, 0, -1>); ShowPosMenu(id); }
        
        // Rotation Menu Controls
        else if (msg == "Rotation")
        {
            ShowRotMenu(id);
        }
        else if (msg == "1 deg")  { gRotStep = 1.0; ShowRotMenu(id); }
        else if (msg == "5 deg")  { gRotStep = 5.0; ShowRotMenu(id); }
        else if (msg == "15 deg") { gRotStep = 15.0; ShowRotMenu(id); }
        else if (msg == "Rot X+") { ApplyRotate(<1, 0, 0>); ShowRotMenu(id); }
        else if (msg == "Rot X-") { ApplyRotate(<-1, 0, 0>); ShowRotMenu(id); }
        else if (msg == "Rot Y+") { ApplyRotate(<0, 1, 0>); ShowRotMenu(id); }
        else if (msg == "Rot Y-") { ApplyRotate(<0, -1, 0>); ShowRotMenu(id); }
        else if (msg == "Rot Z+") { ApplyRotate(<0, 0, 1>); ShowRotMenu(id); }
        else if (msg == "Rot Z-") { ApplyRotate(<0, 0, -1>); ShowRotMenu(id); }
    }

    timer()
    {
        llListenRemove(gListenHandle);
        llSetTimerEvent(0.0);
    }
}
//END
