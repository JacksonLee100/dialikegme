---
name: game-3d-turnaround-art
description: Generate orthographic 3D modeling turnaround reference sheets and clean standalone views (front, back, left side, right side) for ARPG characters, monsters, weapons, and armor assets ready for Image-to-3D reconstruction (Tripo3D, Meshy, Hunyuan3D) and auto-rigging (AccuRIG, Mixamo). Use when the user asks to generate 3D modeling reference images, turnaround sheets, four-view/side character views, A-pose references, or concept art intended for 3D model conversion.
---

# Game 3D Turnaround Art Generator

Generate clean, artifact-free 2D orthographic concept sheets and standalone four-view orthographics (Front, Back, Left Side, Right Side) optimized specifically for Image-to-3D mesh reconstruction and skeletal auto-rigging.

## When to Use

- The user requests 3D modeling reference sheets, turnaround views, or orthographic views (front, back, left, right) for game characters, enemies, weapons, or armor.
- The user wants to convert 2D concept art into 3D models via Tripo3D, Meshy, Hunyuan3D, or Blender.
- The user asks for separate multi-angle character views or isolated weapon/prop references without background noise.

## Core Generation Rules

### 1. Background and Lighting (Preventing Mesh Artifacts)
- Always specify a **pure solid white background (`#FFFFFF`)** with **zero horizontal alignment lines, zero grid lines, zero drop shadows, and zero text labels** (such as "FRONT VIEW", "BACK VIEW", "LEFT VIEW", or "RIGHT VIEW").
- Why: Image-to-3D auto-segmentation models frequently misinterpret horizontal reference lines, floor grids, or gradient shadows as foreground geometry, generating floating thin plates behind or beneath the 3D mesh.
- Use **flat, even studio lighting** with no dramatic rim lights or harsh cast shadows so PBR albedo textures bake cleanly without baked-in lighting artifacts.

### 2. Humanoid Characters (Protagonist & Biped Enemies)
- **Four Separate Standalone Views by Default**: Unless the user explicitly requests only specific angles or a combined multi-view sheet, generate **4 separate standalone images** using a `3:4` aspect ratio:
  1. **Front View** (facing directly toward camera)
  2. **Back View** (facing directly away from camera)
  3. **Left Side View** (profile facing left, showing the character's left side cleanly)
  4. **Right Side View** (profile facing right, showing the character's right side cleanly)
  - Why: Separating views maximizes pixel resolution per angle, captures asymmetric left/right silhouette depth (e.g., grafted left arm vs. normal right arm, hip lantern vs. specimen pouch, backpack depth), and prevents multi-view cropping errors.
- **Strict Symmetrical A-Pose**: Keep arms outstretched at roughly 45 degrees and legs slightly apart with clear negative space between limbs and torso so auto-riggers (AccuRIG / Mixamo) do not fuse arm and torso vertices. In Left/Right side profile views, keep the near arm aligned cleanly so torso and backpack profiles remain legible.
- **Empty Hands**: Keep hands completely empty and relaxed without holding weapons so weapon sockets (`BoneAttachment3D`) can be attached dynamically in-engine.
- **Cross-View Consistency**: Generate the **Front View** first, then pass the Front View (and prior generated angles) in `image_references` for the **Back View**, **Left Side View**, and **Right Side View**. Explicitly lock head/foot vertical scale alignment, hair, shoulder armor, asymmetric limbs/grafts, backpacks, and belt accessories across all 4 angles.

### 3. Non-Humanoid Monsters and Bosses
- Present creatures in a symmetrical, neutral resting pose with tentacles, wings, or limbs spread cleanly apart so limbs do not self-intersect.
- Generate separate standalone views (`3:4` or `1:1`) for Front, Back, Left Side, and Right Side when high reconstruction fidelity is needed, or a `16:9` multi-angle sheet only when requested, ensuring zero dividing lines or text captions between views.

### 4. Isolated Weapons, Limbs, and Armor Pieces
- Generate each weapon, severed graft limb, or armor piece as an **isolated standalone asset** on a pure white background (`#FFFFFF`).
- Align weapons and limbs horizontally along the X-axis (or vertically along the Y-axis for chestplates/helmets) with clear structural anchor points (grips, nerve sockets, collar openings) so origin points can be easily centered in Blender.

## Workflow Steps

1. **Identify Asset Category & Required Angles**: Determine whether the request is a humanoid character, non-humanoid creature, or isolated weapon/armor asset, and confirm whether all 4 views (Front, Back, Left, Right) or a specific subset is requested.
2. **Apply Visual Style & Theme**: Preserve the user's established art direction (e.g., dark Lovecraftian Antarctic expedition gear, iridescent eldritch chitin, glowing bio-electric tentacles, weathered metal PBR details) while enforcing clean silhouettes.
3. **Generate Clean References Sequentially**:
   - **Step 1 (Front View)**: Generate the Front View (`3:4`, pure `#FFFFFF` background, no text/lines).
   - **Step 2 (Back View)**: Generate the Back View (`3:4`, referencing Front View ID, pure `#FFFFFF` background, no text/lines).
   - **Step 3 (Left Side View)**: Generate the Left Side Profile View (`3:4`, referencing Front + Back View IDs, pure `#FFFFFF` background, no text/lines).
   - **Step 4 (Right Side View)**: Generate the Right Side Profile View (`3:4`, referencing Front + Back View IDs, pure `#FFFFFF` background, no text/lines).
   - For weapons/equipment: Generate isolated single-item views (`1:1` or `3:4`, pure `#FFFFFF` background, no text/lines).
4. **Provide Brief Pipeline Tips**: Note any key rigging or Blender origin-alignment tips relevant to the generated asset without verbose boilerplate.

## Gotchas

- **Never include measurement lines or labels**: Even faint grey alignment bars or "FRONT / BACK / LEFT / RIGHT" text will be extruded into solid floating slabs by Tripo3D/Hunyuan3D.
- **Asymmetric Left/Right Accuracy**: Many characters have asymmetric equipment (e.g., a mutated/grafted left arm vs. an armored right arm, or a lantern on one hip and pouches on the other). Explicitly specify which side's silhouette is visible in the Left Side View vs. Right Side View so the 3D reconstructor builds accurate asymmetric depth.
- **Vertical Scale Alignment**: Keep the character's crown of head and boot soles at the exact same vertical frame proportions across Front, Back, Left, and Right views so multi-view 3D tools do not generate horizontal cross-section artifacts.