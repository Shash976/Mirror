# Mirror

A macOS menu bar app that lets you control volume, music and Siri with hand gestures and claps, using your Mac's camera.

## Gestures

| To do this | Do this |
| --- | --- |
| Play or pause | Clap once, with both hands in view |
| Open Siri | Show your open palm, then pinch your thumb and index finger and hold for about half a second |
| Change the volume | Show your palm, turn your hand around, then pinch and move up or down |
| Next track | Show your palm, turn your hand around, then pinch and move right |
| Previous track | Show your palm, turn your hand around, then pinch and move left |

Once you've turned your hand around, you can pinch and move as many times as you like. Each pinch changes one track at most. A small volume display stays on screen while the controls are active, and goes away about 1.5 seconds after your hand leaves the camera's view.

## Requirements

- A Mac with a camera, running macOS 27 or later
- Xcode 27 or later to build it

## Getting started

1. Clone the repository and open the project:

   ```bash
   git clone https://github.com/Shash976/Mirror.git
   open Mirror/Mirror.xcodeproj
   ```

2. In the Mirror target's **Signing & Capabilities** tab, choose your own development team.
3. Press **⌘R** to build and run. Mirror appears in the menu bar, not the Dock.
4. Click the menu bar icon and allow camera access.
5. Click **Open Settings** in Mirror's window, turn on **Mirror** under Accessibility, then click **Relaunch**.

Gestures work while Mirror's window is open. Turn on **Keep gestures on** to use them with the window closed.

## Permissions

- **Camera:** used to see your hands. Frames are processed on your Mac with Apple's Vision framework. Mirror doesn't save them or send them anywhere.
- **Accessibility:** needed to press the play/pause, next and previous keys for you. Volume and Siri work without it.

The App Sandbox is turned off because it kept Mirror from reliably pressing those keys.

## Troubleshooting

**Play/pause, next and previous don't work**

Check that Mirror is turned on under System Settings → Privacy & Security → Accessibility, then relaunch it. If it's on and still doesn't work, quit Mirror and clear its old permissions. Use your own bundle identifier if you changed it:

```bash
tccutil reset Accessibility devplaceholder.TX867Y1P.Mirror
tccutil reset PostEvent devplaceholder.TX867Y1P.Mirror
```

Then run Mirror and turn the permission on again.

**The camera picture is blank**

Allow Mirror under System Settings → Privacy & Security → Camera, then quit and reopen it.

## Known limitations

- Palm and back of hand are swapped on one of your hands. If showing your palm doesn't start a gesture, try your other hand.
- Volume gestures do nothing on outputs without software volume control, such as some HDMI displays.
- Sideways swipes are tuned for a 16:9 camera, so they need a bigger movement on a 4:3 one.
- **Keep gestures on** turns itself off each time you relaunch Mirror.

## How it works

Each camera frame goes through these steps:

1. [`CameraManager`](Mirror/CameraManager.swift) captures the frame.
2. [`HandTracker`](Mirror/HandTracker.swift) finds up to two hands and works out whether you're pinching and which side of your hand is showing.
3. [`ClapDetector`](Mirror/ClapDetector.swift) looks for two palms coming together quickly, and [`GestureMachine`](Mirror/GestureMachine.swift) follows the one-hand gestures.
4. [`MediaKey`](Mirror/MediaKey.swift) presses media keys, [`ControlModel`](Mirror/ControlModel.swift) changes the volume, and [`VolumeHUD`](Mirror/VolumeHUD.swift) shows the result on screen.

The menu bar window is in [`MyApp`](Mirror/MyApp.swift).
