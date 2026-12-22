# Build everything with Swift Package Manager

SEREVON has no Xcode project. The modules and the app are Swift package targets, and a script assembles `SEREVON.app` from the release build. The free Command Line Tools are enough to build and test, CI needs no Xcode project, and contributors never fight `project.pbxproj` merge conflicts. Xcode still opens `Package.swift` for editing and Instruments for profiling.

## Considered options

- An Xcode project: the usual path for Mac apps, but it needs the full Xcode install to build and produces merge conflicts.
- XcodeGen or Tuist: generate the project, but add a tool to install and learn.
