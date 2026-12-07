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

float MIN_SIZE = 0.01;
float MAX_SIZE = 64.0;

vector ClampScale(vector s)
{
    if (s.x < MIN_SIZE) s.x = MIN_SIZE;
    else if (s.x > MAX_SIZE) s.x = MAX_SIZE;
    if (s.y < MIN_SIZE) s.y = MIN_SIZE;
    else if (s.y > MAX_SIZE) s.y = MAX_SIZE;
    if (s.z < MIN_SIZE) s.z = MIN_SIZE;
    else if (s.z > MAX_SIZE) s.z = MAX_SIZE;
    return s;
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

// Saves current size, local positions, and attachment position/rotation to persistent Linkset Data
SaveStateToLSD(string prefix)
{
    integer count = llGetNumberOfPrims();
    llLinksetDataWrite(prefix + "_count", (string)count);
    llLinksetDataWrite(prefix + "_rootPos", (string)llGetLocalPos());
    llLinksetDataWrite(prefix + "_rootRot", (string)llGetLocalRot());
    
    integer i;
    for (i = 1; i <= count; i++)
    {
        list p = llGetLinkPrimitiveParams(i, [PRIM_SIZE, PRIM_POS_LOCAL, PRIM_ROT_LOCAL]);
        llLinksetDataWrite(prefix + "_s_" + (string)i, (string)llList2Vector(p, 0));
        llLinksetDataWrite(prefix + "_p_" + (string)i, (string)llList2Vector(p, 1));
        llLinksetDataWrite(prefix + "_r_" + (string)i, (string)llList2Rot(p, 2));
    }
}

integer HasSavedState(string prefix)
{
    return (llLinksetDataRead(prefix + "_count") != "");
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
        string sStr = llLinksetDataRead(prefix + "_s_" + (string)i);
        string pStr = llLinksetDataRead(prefix + "_p_" + (string)i);
        string rStr = llLinksetDataRead(prefix + "_r_" + (string)i);
        
        if (sStr != "")
        {
            if (i == 1)
            {
                batch += [PRIM_SIZE, (vector)sStr];
                if (llGetAttached() != 0)
                {
                    batch += [
                        PRIM_POSITION, (vector)llLinksetDataRead(prefix + "_rootPos"),
                        PRIM_ROTATION, (rotation)llLinksetDataRead(prefix + "_rootRot")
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
    
    string info = "Resize Attachment v2 (Prims: " + (string)llGetNumberOfPrims() + ")\n"
                + "Axis: [" + gAxis + "] | Step: [" + pct + "] | Settings: [" + savedStatus + "]\n"
                + "Size: " + FormatVector2(llGetScale());
    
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
    
    llDialog(id, "Select Root-Aligned Axis/Axes to Resize:\n(X = Width, Y = Depth, Z = Height)", buttons, gChannel);
}

ShowPosMenu(key id)
{
    llListenRemove(gListenHandle);
    gChannel = -100000 - (integer)llFrand(900000);
    gListenHandle = llListen(gChannel, "", id, "");
    llSetTimerEvent(120.0);
    
    string mm = (string)llRound(gPosStep * 1000) + "mm";
    string info = "Position Nudger (Step: " + mm + ")\n"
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
    string info = "Rotation Nudger (Step: " + deg + ")\n"
                + "Tilt or turn your hat on its local axes:";
    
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
    
    string info = "Save & Restore (Persistent Linkset Data)\n"
                + "• Save Settings: Stores your current fit.\n"
                + "• Restore Settings: Snaps back to your saved fit.\n"
                + "• Reset Original: Restores the hat's initial factory fit.";
    
    list buttons = [
        "Save Settings", "Restore Settings", "Reset Original",
        "Back", "Close"
    ];
    
    llDialog(id, info, buttons, gChannel);
}

ShowDeleteConfirm(key id)
{
    llListenRemove(gListenHandle);
    gChannel = -100000 - (integer)llFrand(900000);
    gListenHandle = llListen(gChannel, "", id, "");
    llSetTimerEvent(120.0);
    
    string info = "Permanently delete the resizer script?\n\n"
                + "(Your hat keeps its current size, position, and rotation, and becomes 100% script-free.)";
    
    list buttons = [
        "Yes, Delete", "No, Cancel"
    ];
    
    llDialog(id, info, buttons, gChannel);
}

// Root-Aligned Scaling Engine: scales child prims along the ROOT prim's X/Y/Z axes, even if rotated
ApplyResize(float direction)
{
    float factor = 1.0 + (gStep * direction);
    vector mult = <1.0, 1.0, 1.0>;
    
    if (llSubStringIndex(gAxis, "X") != -1) mult.x = factor;
    if (llSubStringIndex(gAxis, "Y") != -1) mult.y = factor;
    if (llSubStringIndex(gAxis, "Z") != -1) mult.z = factor;
    
    integer count = llGetNumberOfPrims();
    list batch = [];
    integer i;
    
    for (i = 1; i <= count; i++)
    {
        list params = llGetLinkPrimitiveParams(i, [PRIM_SIZE, PRIM_POS_LOCAL, PRIM_ROT_LOCAL]);
        vector curSize = llList2Vector(params, 0);
        vector curPos  = llList2Vector(params, 1);
        rotation localRot = llList2Rot(params, 2);
        
        if (i == 1)
        {
            vector nextRootSize = ClampScale(<curSize.x * mult.x, curSize.y * mult.y, curSize.z * mult.z>);
            batch += [PRIM_SIZE, nextRootSize];
        }
        else
        {
            // Map root scale multipliers onto the rotated child prim's local axes
            vector xAxis = <1.0, 0.0, 0.0> / localRot;
            vector yAxis = <0.0, 1.0, 0.0> / localRot;
            vector zAxis = <0.0, 0.0, 1.0> / localRot;
            
            float sx = llVecMag(<xAxis.x * mult.x, xAxis.y * mult.y, xAxis.z * mult.z>);
            float sy = llVecMag(<yAxis.x * mult.x, yAxis.y * mult.y, yAxis.z * mult.z>);
            float sz = llVecMag(<zAxis.x * mult.x, zAxis.y * mult.y, zAxis.z * mult.z>);
            
            vector nextSize = ClampScale(<curSize.x * sx, curSize.y * sy, curSize.z * sz>);
            vector nextPos  = <curPos.x * mult.x, curPos.y * mult.y, curPos.z * mult.z>;
            
            batch += [
                PRIM_LINK_TARGET, i,
                PRIM_SIZE, nextSize,
                PRIM_POS_LOCAL, nextPos
            ];
        }
    }
    
    llSetLinkPrimitiveParamsFast(1, batch);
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
            SaveStateToLSD("orig");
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
            // Clean up Linkset Data before removing script so no leftover data remains
            llLinksetDataReset();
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
            ShowSaveLoadMenu(id);
        }
        else if (msg == "Reset Original")
        {
            RestoreStateFromLSD("orig");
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
