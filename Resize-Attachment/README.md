# Resize Attachment v2 (LSL Resizer, Positioner & Rotator)

A lightweight, single-script Linden Scripting Language (LSL) tool, one for Second Life and one for OpenSimulator that lets users resize, position, and rotate single-prim or multi-prim (linkset) attachments. 

Designed primarily for attachments for example, hats and headwear, it features root-aligned non-uniform scaling, persistent Linkset Data (LSD) save states, and a self-deleting script option for lag-free wear.

---

## Features

* **Single-Prim & Linkset Ready:** Uses batched updates (`llSetLinkPrimitiveParamsFast`) to smoothly scale all prims in a linkset simultaneously without script delay.
* **Root-Aligned Axis Scaling:** Scale uniformly (`XYZ`) or stretch along specific axes (`X`, `Y`, `Z`, `XY`, `XZ`, `YZ`). Child prims automatically map to the root prim's axes, even if rotated.
* **Precision Position & Rotation Nudging:** Fine-tune attachment placement in millimeter increments (`1mm`, `5mm`, `20mm`) and degree increments (`1°`, `5°`, `15°`) without opening the build menu.
* **Persistent Save & Restore:** Automatically backs up the object's original factory fit on first run and allows users to save/restore custom presets using Linkset Data (`llLinksetDataWrite`).
* **Script Self-Deletion:** Includes a safe "Delete" option that wipes temporary Linkset Data and removes the script from the object's inventory while preserving all size and position adjustments.
* **Low Lag:** Dynamically opens random negative listen channels only when touched by the owner and automatically closes listeners after 2 minutes of inactivity.

---

## Installation

1. Rez your attachment on the ground (or wear it).
2. Right-click the object and select **Edit**.
3. Go to the **Content** tab.
4. Click **New Script** (or drag and drop the `.lsl` file into the Contents folder).
5. Open the script, paste the code, and click **Save**.
6. *(Optional)* Set script permissions to **No Modify / Copy / No Transfer** (or your preferred creator permissions) before distributing to customers.

> **Note:** On initial save/rez, the script automatically records the object's current size, child prim positions, and attachment transforms as the **Original** factory state. Ensure your attachment is positioned and sized properly before dropping the script in for the first time.

---

## User Instructions (In-World Usage)

Touch (left-click) the worn attachment to open the main dialog menu:

### 1. Resizing (Main Menu)
* **Step Size (`1%`, `5%`, `10%`, `25%`):** Choose how much the object grows or shrinks per click.
* **Axis (`Axis: XYZ`):** Click to choose which dimensions to scale:
  * `XYZ` – Uniform scaling (all directions)
  * `X` – Width
  * `Y` – Depth
  * `Z` – Height
  * `XY`, `XZ`, `YZ` – Two-axis combinations
* **Grow / Shrink:** Increase or decrease the size based on your chosen step and axis.

### 2. Position Nudger
* Click **Position** from the main menu.
* Select your movement step (`1mm`, `5mm`, or `20mm`).
* Use **X+ / X-**, **Y+ / Y-**, and **Z+ / Z-** to nudge the attachment on your avatar.

### 3. Rotation Nudger
* Click **Rotation** from the main menu.
* Select your rotation step (`1 deg`, `5 deg`, or `15 deg`).
* Use **Rot X+ / X-**, **Rot Y+ / Y-**, and **Rot Z+ / Z-** to tilt or turn the attachment.

### 4. Save / Load
* Click **Save / Load** from the main menu:
  * **Save Settings:** Saves your current custom size, position, and rotation.
  * **Restore Settings:** Reverts back to your last saved custom fit.
  * **Reset Original:** Restores the attachment to its original factory dimensions and placement.

### 5. Deleting the Script
* Once you are happy with the fit, click **Delete** -> **Yes, Delete**.
* The script will clean up its saved memory and remove itself from the object, leaving your attachment 100% script-free. *(Tip: Make a backup copy of your attachment in your inventory before deleting the script!)*

---

## Technical Specifications & Limits

* **Minimum Prim Size:** `0.01m`
* **Maximum Prim Size:** `64.0m`
* **Menu Timeout:** `120 seconds`
* **Storage:** Uses `llLinksetDataWrite` (`orig_` and `user_` prefixes). Note that Linkset Data persists across inventory transfers unless reset via the **Delete** function.

---

## License & Credits

* **Author:** Ida Diesel (2026)
* **License:** MIT License (see `LICENSE` file). Please retain the header comment block in the source code when redistributing or using in your creations.
