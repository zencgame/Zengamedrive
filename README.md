# ZenDrive
2021 BMW 430i xDrive Coupé (4-Series) by [Ddiaz Design](https://sketchfab.com/3d-models/2021-bmw-430i-xdrive-coupe-4-series-3d507e8432494480b31bdc0dcdcf51d5), [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/). The open-top adaptation and paint changes share the same license.

## Drive
Landscape, ARM64. Hold GAS to accelerate, BRAKE to stop and then reverse. Steer with the two arrows. On desktop use WASD or cursor keys. CAMERA cycles chase, driver and orbit views. CAR switches between the coupe and an open-top adaptation. WEATHER cycles clear, dusk, night and rain. RESET returns to the starting street. Drive east from the center to reach the covered expressway.

The map is a compact procedural grid. Traffic follows straight routes. Handling uses a speed-sensitive bicycle model with a lateral grip limit. Reflections use a local environment probe and PBR materials. The 60 fps cap, 75% 3D render scale and batched buildings target foldable displays. Frame rates depend on the device.

## Build
Use Godot 4.4.1 with matching Android templates, JDK 17 and Android SDK build tools 35. Configure the SDK and debug keystore in Editor Settings, then run the following from the project directory.

    mkdir -p build
    godot --headless --import
    godot --headless -s smoke.gd
    godot --headless --export-debug Android build/ZenDrive.apk

GitHub Actions builds a debug APK on main and manual runs. Each clean runner creates a new debug key, so switching builds may require uninstalling the older app.
