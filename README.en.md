[Türkçe](README.md) | **English**

# Freekick / Lab

A procedural 3D free-kick training game for Godot 4.7, played with a keyboard and mouse.

## Getting started

A separate playable scene with detailed characters is available at `scenes/detailed_training.tscn`; open it in Godot and press **F6**. The main scene uses the same updated characters. Nine parts created in Blender are connected to the existing IK through `assets/models/football_parts.glb`; the editable source is `assets/models/source/football_parts.blend`.

Open `project.godot` in Godot **4.7.2** and press **F5**. The game starts through `scenes/loading.tscn`, showing an interactive tutorial on first launch and the main menu on subsequent launches. Turkish is selected if the computer language is Turkish; otherwise English is used. You can change the language in the menu. Blender is not required to play. Editable `.blend` sources are kept in source directories containing `.gdignore`; the game uses GLB and PNG files.

The splash screen displays **Created by Ahmet Kayra**. The web download/engine startup screen uses a custom animated HTML shell; the native boot splash uses a custom PNG, followed by an animated loading screen once the engine starts. This replaces the Godot logo. The credit is not repeated during subsequent scene transitions.

## Source package for GitHub

Run `python tools/prepare_source.py` to create `build/FreeKick-Source.zip`, with `project.godot` at the ZIP root. Engine files, local saves, passwords, builds and test outputs are excluded. Extract this ZIP when uploading the source directories to GitHub. The script does not automatically commit, push or publish anything.

Git ignores `.godot/`, `.tools/`, `test-output/` and `build/`. Keep `.gd`, `.tscn`, `.tres`, `.uid`, `.import` files and game assets. Windows x64/x86 presets are retained, with output paths under `build/windows/`. For web builds, see [WEB_EXPORT.md](WEB_EXPORT.md).

## Controls

- **Click/drag on or beside the goalposts:** Adjust shot direction. Aim outside the goal for curved shots.
- **Click/drag on the ball:** Choose a contact point on the ball inside the white corner markers. Side contact changes spin; lower/upper contact changes the launch angle.
- **Automatic kicking technique:** Choose only direction, contact point and power. The right foot opens or closes continuously according to direction and contact; there is no separate shot-type menu.
- **Hold/release Space:** Build power and release to shoot. The on-screen shoot button also works by holding and releasing.
- **R / Retry:** Retry with existing settings after a missed shot; after a goal, move to a randomly selected new position. The old position remains on the results screen so you can replay the goal.
- **Tab / Training:** Set perpendicular distance from the goal line to 17–30 m, lateral position to ±25 m, one to five wall players and an Easy/Balanced/Hard goalkeeper. Balanced is the default. Changes prepare a new attempt. Choose a ball-focused camera or one behind and above the player.
- **Esc:** Return to the results screen during replay, or to the main menu during normal play.
- **First-launch tutorial:** Interactive lessons for aiming, power, curve and free practice; scoring is not required. It can be skipped or reopened from the main menu. During preparation, **?** opens a quick controls guide.
- **Trajectory trail:** Toggle visibility even during a shot.
- **GOAL! box / Watch goal:** View a cinematic replay from seven angles. Use **← / →** to change angles. Each angle plays entirely at ×0.25 slow motion. The bottom panel shows actual launch speed, recorded instantaneous speed, spin direction, revolutions per second and shot power. These are real shot values, not slowed-down display speeds. **Esc / Back** returns to the same results screen; **R** prepares a new attempt.

Contacting the **bottom** of the ball raises the launch angle; contacting the **top** lowers it. Since lower contact adds height, aiming directly at the top corner may send the ball over the goal. For a shot over the wall from 21 m, try approximately 65% lower contact, a low aim marker toward the corner behind the wall and **35–45% power**. From 16 m, less power is needed; from 30 m, use less pronounced lower contact. Recommended power depends on distance and contact.

**Knuckleball:** Choose a point slightly below the center, about 20% of the radius downward. A knuckleball-zone label appears (ÖLÜ YAPRAK BÖLGESİ in Turkish). From 21 m, try roughly **60–70% power**. No separate shot type is selected: this contact and sufficient speed reduce rotation and activate irregular aerodynamic wake forces. The ball may make small, unexpected lateral and vertical deviations, and each attempt differs. The arrow does not predict random aerodynamic motion. Very weak shots reduce this effect; side contact or contact further down produces normal curve or loft.

A Balanced goalkeeper can save ordinary shots toward the open corner. Select Easy for practice. **Right-side contact curves left**, and **left-side contact curves right**. From 21 m, 75% side contact and approximately 55% power can produce about 1.6–1.9 m of curve, allowing shots around either edge of the wall. Power and distance also affect flight. The wall covers the near post and the goalkeeper covers the open side.

Before the shot, the cyan arrow responds to direction, contact and power. It indicates the tendency to rise and curve over the first few meters; the arrowhead follows the final direction of the line. It does not predict the entire trajectory or where the ball reaches the goal. The aim marker defines the approach of a neutral, center-contact shot; upper/lower contact and curve modify that flight. There is no aim compensation to cancel out contact effects. Adjust direction and contact together to reach a corner; no target-seeking force is applied during flight.

The camera is eight meters behind the ball, 1.7 meters high and slightly to the right. A fixed 26° field of view avoids zoom that would enlarge the wall at longer distances; the goal, wall and pitch depth remain visible together. The player does not block the frame during preparation, enters from the left to kick and moves left afterward. Settings are in a dropdown; contact selection, power suggestions and distance information are visible on the pitch.

Wall players are approximately **1.72 m** tall; their models and physical obstacles are scaled together. In training, the wall is placed 60% of the distance from the ball to the near post, with a minimum distance of **9.15 m**. The wall therefore moves farther from the ball for longer shots. For centered shots from 16/21/30 m, wall distances are approximately 9.7/12.7/18.1 m. The actual distance appears in the training menu. Jump height is approximately 24 cm.

## Movement and physics

After each goal, the next position is determined by two independent choices: a 70% chance of 17–24 m and a 30% chance of more than 24 m up to 30 m; laterally, a 70% chance of −10…+10 m and a 30% chance of the outer regions. Positions use whole meters, so 24 m belongs to the first group and outer lateral regions are ±11…25 m. The previous position is not repeated. The distance slider measures perpendicular distance to the goal line; the HUD shows actual diagonal distance. The entire ball stays outside the 16.5 m penalty-area boundary; invalid inputs are also clamped to a safe range. Pitch width was increased to 68 m to accommodate ±25 m positions.

Goalkeeper head tracking is limited in local torso axes to ±65° sideways, 35° down and 25° up, with bounded angular speed. The neck does not rotate 180° when the ball passes behind. While standing and not holding the ball, the goalkeeper can turn the whole body smoothly toward it. The arms gather before takeoff, the near leg bends further during a dive, and the knees absorb landing impact. The Blender boot/foot model retains the ball contact point and existing foot IK targets.

The **Advanced features** button opens ball physics in the right panel. Mass, kick force, gravity, air drag, curve, bounce, ground friction and knuckleball effect are adjustable. Scroll the panel to reach additional settings. Changes prepare a new attempt; settings are locked in flight. **Reset physics to defaults** restores all values together. Default mass is 0.46 kg, kick force ×0.98, air drag ×1.10, curve ×0.80, bounce 0.32 and friction 0.72. Increasing mass lowers launch speed for the same foot impulse. Aim, direction arrow, goalkeeper prediction and actual flight use the same settings.

During a high lateral dive, the upper hand reaches toward the ball while the other arm balances the body and the legs spread farther apart. During a low dive, the leading hand reaches toward the ball while the other arm balances the torso; two-handed catches are retained at medium heights. After takeoff, the body moves slightly forward; impact absorption and recovery continue during the side landing. Procedural IK was chosen instead of requiring Blender animation clips. References: [FIFA — high dives](https://www.fifatrainingcentre.com/en/environment/fifa-goalkeeper-training/goalkeeping-fundamentals/learning-to-dive-high.php), [FIFA — diving fundamentals](https://www.fifatrainingcentre.com/en/environment/fifa-goalkeeper-training/goalkeeping-fundamentals/learning-to-dive.php), [goalkeeper diving joint biomechanics](https://pmc.ncbi.nlm.nih.gov/articles/PMC7739716/).

Characters consist of simple geometry. No premade animation clips, AnimationPlayer or prerecorded ball trajectories are used. Arm and leg targets are generated at each physics step; two-bone analytical IK computes joint positions. The supporting foot is fixed in world space during the kick.

The run-up consists of four alternating steps. The planted foot stays fixed in world space while the other foot moves along a smooth arc to the next placement, with the boot angle changing in the air. The final left-foot placement becomes the supporting foot directly; the right foot draws back from its actual last placement. Foot targets do not jump during the transition from running to kicking. Weight transfer, shoulder rotation and arm balance are integrated with existing IK motion.

The pitch uses color, OpenGL normal and roughness maps from `texture/grass/Grass005_1K-PNG`, tiled in world coordinates while retaining mowing stripes. Stadium roofs and support beams, light towers, seat backs, dugouts and corner flags complete the environment. Character details include collars, shirt stripes, crests, necks, faces, knees/elbows, shorts hems, sock bands, boot soles/laces and goalkeeper gloves. Models remain stylized procedural geometry. Running arm swings, shoulder rotation during the backswing, torso rotation through contact, counter-arm balance and limited head tracking are generated during the kick; torso rotation is also recorded for replays.

The goalkeeper's prediction accounts for ground bounce and rolling for low balls. Low dives begin later, bring the torso closer to the ground and extend the ground-level contact window. After correcting the torso to prevent ground penetration, glove targets are solved again so the correction does not lift the hands away from the ball. Balanced goalkeepers read 82% of spin and Hard goalkeepers 96%. After takeoff, body direction is locked, with limited hand corrections based on the last observed motion. Well-placed powerful shots to distant corners can still score.

A single impulse is applied when the toe reaches the selected point on the ball surface. The foot follows a Hermite curve; its derivative at contact determines kicking speed. Offset from the center of contact and friction effects of foot orientation produce ball spin. Physics uses Jolt at a fixed 120 Hz, applying air drag and Magnus force throughout flight.

The wall and goalkeeper are physical obstacles. Easy/Balanced/Hard goalkeepers estimate the shot from ball motion after reaction delays of 300/190/100 ms, respectively. They read curve partially, update decisions at short intervals, plant their feet, crouch and lock direction after takeoff. Lateral reach around the pelvis, vertical jumps for high shots, knee tucking, head tracking, landing and standing up with arm support are generated using live IK targets. Glove and head colliders follow the visible limbs. Difficulty changes reaction time, lateral stepping, jump speed and curve-reading ability. A goal requires the entire ball to cross the goal plane within the inner post boundaries. Net collisions absorb ball energy.

Shot spin is capped at 110 rad/s. Jolt's angular velocity limit is set to 125 rad/s to prevent the engine from cutting spin prematurely. Side-contact friction produces substantial curve, whereas upper/lower contact produces more limited vertical spin. Magnus force uses the same cross-product law on all axes.

The goal net uses real-time **PBD cloth** simulation: 411 particles, 2,330 structural/shear/bending links, Verlet integration, gravity and damping. The front frame, ground edge and upper rear attachment are fixed. Side/rear/top panels share stitched nodes, allowing free vertical seams to pull neighboring panels. Ball force is transferred to nodes near contact, and the reaction force on the ball is calculated from current net node positions and velocities. Contact is detected on the sagging, moving panel; local contact constraints form an outward pocket around the ball. Stretch can reach approximately 65–85 cm in hard-shot tests before tension and damping restore the net. The fine mesh follows simulation nodes and is pushed outward from the contacting ball surface; no canned wave animation is used. The net has no self-collision or tearing. The CPU solver operates only during and after goals; continuous sphere contact is checked against moving net triangles between the ball's previous and current positions. Fast crossings of rear, side and top panels and seams are corrected, transferring energy to the net; distant backup barriers are retained.

The goalkeeper plants the foot during initial takeoff, tucks the legs by different amounts in the air and absorbs impact with the torso during landing, followed by a short slide. On real hand contact, a slow ball reachable with both hands is caught and carried. Hard or one-handed contacts deflect the ball back into the pitch or sideways; body contact produces a physical block. The goalkeeper does not know future knuckleball fluctuations. Characters still use procedural IK, not full-body ragdolls.

The knuckleball model uses smoothly changing aerodynamic forces activated at low spin, generated from a random but fixed per-shot seed. The same seed produces the same flight at the same physics steps; no random per-frame velocity or position offsets are applied. Force is capped at 2 N and suppressed at high spin. This is a research-inspired gameplay approximation, not a full CFD solution. References: [Hong & Asai — Unsteady aerodynamic force on a knuckle ball in soccer](https://www.jstage.jst.go.jp/article/jjpehss/advpub/0/advpub_09053/_article/-char/en), [Müller et al. — Position Based Dynamics](https://doi.org/10.2312/PE/vriphys/vriphys06/071-080).

The replay system records the ball transform, character IK targets and net particles at 60 Hz during the actual shot. Seven cameras show this recording without recalculating physics, so random knuckleball flight and net deformation remain identical from every angle. The live ball is frozen; when replay ends, the current result, camera and net motion are restored. Starting a new attempt clears the recording, goalkeeper-held ball and net response together.

## Magnus and developer settings

In the advanced ball settings, the **Magnus effect** switch enables or disables spin-induced aerodynamic force. The **Magnus strength** numeric field accepts values from 0.00 to 1.50; the slider and numeric field update the same actual physics parameter. The FreeKick Lab ball physics panel inside Godot provides the same switch and strength field; there is no separate physics mode. Settings are locked during flight.

## Audio

Seven original WAV files in `assets/audio` were synthesized for this game: grass footsteps, kick, ground/player collision, post, net, goal reaction and crowd ambience. No external recordings were downloaded; the generation source is `tools/generate_audio.py` and documentation is in `assets/audio/README.md`. Footsteps play on foot placement, and the kick sound plays at actual foot contact. Effects are heard from their pitch positions; crowd ambience loops quietly. Replays record sound event timings and play them at a lower pitch during slow motion. Changing angles or restarting stops pending effects.

## Verification

```powershell
godot --headless --path . --script tests/game_tests.gd
godot --headless --path . --script tests/playability_tests.gd
godot --headless --path . --script tests/cinematic_tests.gd
godot --headless --path . --script tests/cloth_knuckle_tests.gd
godot --headless --path . --script tests/physics_settings_tests.gd
godot --headless --path . --script tests/keeper_upgrade_tests.gd
godot --headless --path . --script tests/presentation_tests.gd
godot --headless --path . --script tests/menu_training_tests.gd
godot --headless --path . --script tests/extreme_shot_tests.gd
```

Tests check the contact/spin relationship, IK bone lengths, rotated toe reaching the selected point, stationary ball before contact, single impulse, supporting foot, physical collisions, goal boundaries, resets and 30/144 FPS comparisons. Playability tests verify actual flight ordering for lower/center/upper contact at the same direction and power, wall placement at 16/21/30 m, goals over the wall, goals curving around either edge below head height and the goalkeeper's save/landing/recovery phases.

Cinematic tests check actual goals, net contact, arrow shape, seven angles, score retention, Esc and resetting during replay. Cloth/knuckleball tests verify fixed edges, impact propagation, stretch limits, solver time, low spin, varying aerodynamic forces, matching seeded flights at 30/144 FPS and real two-handed catches. For visual verification, create the `test-output` directory and run the command below. Actual mouse input, two window sizes, settings, goal box, seven replay angles, cloth contact, knuckleball zone and goalkeeper reach/landing/recovery/catch frames are saved as PNGs.

Advanced physics tests verify that mass/force/gravity/drag settings agree with aiming calculations during actual shots, along with reset behavior, settings locking, curve and bounce. Single-step surface crossings are tested for rear/side/top net panels and seams; live 130 m/s balls are also checked to ensure they remain inside the net.

```powershell
New-Item -ItemType Directory -Path test-output -Force | Out-Null
godot --path . --script tests/visual_check.gd
```

## License and developer

FreeKick was developed by **Ahmet Kayra Maden**.

This project is licensed under the [MIT License](LICENSE). Anyone using, modifying or distributing the project must preserve the copyright notice and the MIT license text. The MIT license does not require the developer's name to be displayed in the game or on the splash screen.
