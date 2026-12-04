# Shadow Quest

Shadow Quest is a 2D HCI prototype. Explore a single maze, collect three embers, and reach the gate. Each ember adds 100 points. Spikes cost one of your three lives and send you back to the entrance while keeping collected embers. The run ends when you reach the open gate or lose your last life.

![Shadow Quest main menu with Start Game, Instructions, and Exit Game buttons](docs/screenshots/main-menu.png)

## Play in a browser

[Play Shadow Quest on GitHub Pages](https://mohamed2ze.github.io/shadow-quest/) using a keyboard and a WebGL 2 browser. In the web build, confirming Exit ends the game and offers a way back to the main menu.

To build and run the same web export in Docker, use the commands below from the repository root. The first build downloads and verifies the Godot editor and export templates.

```sh
docker build -t shadow-quest .
docker run --rm -p 127.0.0.1:8090:8080 shadow-quest
```

Open [http://localhost:8090](http://localhost:8090). GitHub Actions uses the same Docker build to test and export the site when changes land on `main`.

## Run the project

Open `project.godot` in Godot 4.6.x and press **F5** to start at the main menu. Godot 4.6.3 was used for verification.

To run from this folder with the Godot binary on your path, import the assets once, then launch the game.

```sh
godot --headless --path . --editor --import --quit
godot --path .
```

- **Arrow keys or WASD** move the player. Tap to move one tile or hold to keep moving.
- **Esc** pauses and resumes. In a confirmation dialog it cancels the action.
- **Tab / Shift+Tab** cycle buttons. **Enter / Space** activate the focused button. Mouse clicks also work.
- Use **Instructions** on the main menu for the objective and controls.

## How the interface demonstrates HCI

| Principle | Where to see it |
| --- | --- |
| Visibility | The game always shows the level, score, remaining lives, ember count, and current status. The gate uses different symbols for locked and open states. |
| Feedback | Buttons change with hover, press, and keyboard focus. Collecting an ember updates the HUD and shows a +100 message. The player marker flashes after damage, and the HUD shows the life loss and return to the entrance. |
| Error prevention | Restart and Exit ask for confirmation. Cancel starts focused and Esc cancels. Cancelling recovers the prior screen, state, and focus. Closing the game window also asks for confirmation. |
| User control | Players can pause and resume with Esc or buttons, restart a run, return to the main menu, or exit. Pausing freezes movement and the maze animation. |
| Consistency | Menus reuse the same typography, button states, keyboard navigation, and confirmation layout. Instructions use symbols and colors that match the maze. |
| Simplicity | One level, one objective, and a few controls keep the focus on interaction. |

![Maze after collecting an ember, with 100 points and three lives shown in the sidebar](docs/screenshots/gameplay.png)

![Restart confirmation with Cancel and Restart buttons over the paused maze](docs/screenshots/restart-confirmation.png)

## End-to-end smoke test

After importing the project, run the headless smoke test.

```sh
godot --headless --path . --script res://tests/smoke.gd
```

The test opens the main scene and sends keyboard events through the game. It checks menu navigation, wall collisions, collection, paused movement, confirmation and cancellation, win, restart, game over, window-close protection, and confirmed exit.

## Group demo and presentation

The [captioned gameplay cut](Shadow%20Quest%20-%20Gameplay%20Demo.mp4) runs 2 minutes and 21 seconds. Use the footage to prepare a submission featuring each group member.

For the **2–3 minute video**, spend about 20 seconds on the main menu and instructions, 45 seconds on movement, score, and life changes, 40 seconds on pause and confirmation, and 40 seconds showing the win and game-over outcomes in separate runs. Have group members explain the parts they developed and check the final cut together.

For a no-damage win, start a fresh run and tap the directions below in order. Each comma separates a movement segment, and a number means to tap the preceding direction that many times.

```text
R2, D2, L2, D2, R6, U2, L2, U2, R8, D6, L2, R2, D4
```

To demonstrate damage, use `R2, D2, L2, D2, R2, D2, R3` from the entrance. The first two traps send the player back to the same entrance. Repeat the route after each hit to show game over.

For the **10-minute presentation**, allow a minute for the goal, two minutes for the interface and controls, four minutes for a live playthrough and confirmation flows, and three minutes for the HCI design decisions and questions. Assign each group member a speaking or demonstration segment. Submit the complete Godot project and 2–3 minute video to the course folder using the group naming convention in the assignment.

## Credits

The portal illustration, logo, maze symbols, and game board were drawn in GDScript for this project. The bundled [Noto Sans Display](assets/Noto-LICENSE.txt) and [DejaVu Serif](assets/DejaVu-LICENSE.txt) fonts include their notices.
