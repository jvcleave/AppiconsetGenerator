# AppIconset Generator

A macOS SwiftUI utility that generates Xcode-ready `AppIcon.appiconset` folders from a single source image.

## What It Does

- Loads one input image (`png`, `jpg`, `tiff`, `heic`, `gif`, `bmp`, `pdf`, etc.)
- Uses Core Image to aspect-fill and center-crop each icon to exact pixel dimensions
- Writes all icon PNGs plus `Contents.json` for:
  - `macOS`
  - `iOS`
  - `Both` (separate macOS and iOS outputs)

## How To Use

1. Open and run the app target in Xcode (`StoreAssetsBundleGenerator`).
2. Choose a target platform:
   - `macOS`
   - `iOS`
   - `macOS + iOS` (Both)
3. Click `Browse...` for **Input Image** and choose a source image.
4. Click `Browse...` for **Output Folder** and choose where to write output.
5. Click the generate button.

## Output Layout

- `macOS` mode:
  - `<output>/AppIcon.appiconset`
- `iOS` mode:
  - `<output>/AppIcon.appiconset`
- `macOS + iOS` mode:
  - `<output>/macOS/AppIcon.appiconset`
  - `<output>/iOS/AppIcon.appiconset`

Each `AppIcon.appiconset` contains:

- the generated `.png` icons
- `Contents.json` with filename, idiom, size, and scale entries

## Using The Generated Icons In Xcode

1. In your app project, open `Assets.xcassets`.
2. Add or select an app icon set.
3. Replace that set's contents with the generated `AppIcon.appiconset` files.
4. In target settings, ensure **App Icons and Launch Screen** points to that icon set.

For iOS apps, use the iOS-generated icon set (includes `iphone`, `ipad`, and `ios-marketing` entries).

## Tips

- Use a high-resolution square source image (1024x1024 or larger).
- If icon updates do not appear immediately, clean the build folder and rebuild.

