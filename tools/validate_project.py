#!/usr/bin/env python3
"""Static sanity checks for the hand-maintained Xcode project.

Run with any Python 3.10+ (no third-party packages required):
    python tools/validate_project.py

This does not replace compiling with Xcode; it catches project wiring,
Info.plist, asset catalog and packaging mistakes before opening a Mac.
"""

from __future__ import annotations

import json
import plistlib
import re
import struct
import sys
import xml.etree.ElementTree as ET
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PROJECT_NAME = "AihuishouMulti"
PROJECT_DIR = ROOT / f"{PROJECT_NAME}.xcodeproj"
PBXPROJ = PROJECT_DIR / "project.pbxproj"
SOURCE_ROOT = ROOT / PROJECT_NAME
ASSETS = SOURCE_ROOT / "Resources" / "Assets.xcassets"

checks = 0
errors: list[str] = []


def check(condition: bool, message: str) -> None:
    global checks
    checks += 1
    if not condition:
        errors.append(message)


def section(text: str, name: str) -> str:
    pattern = rf"/\* Begin {re.escape(name)} section \*/(.*?)/\* End {re.escape(name)} section \*/"
    match = re.search(pattern, text, re.S)
    return match.group(1) if match else ""


def png_header(path: Path) -> tuple[int, int, int, int]:
    with path.open("rb") as handle:
        signature = handle.read(8)
        if signature != b"\x89PNG\r\n\x1a\n":
            raise ValueError(f"{path} is not a PNG")
        length = struct.unpack(">I", handle.read(4))[0]
        chunk_type = handle.read(4)
        data = handle.read(length)
        if chunk_type != b"IHDR":
            raise ValueError(f"{path} has no IHDR chunk")
        width, height, bit_depth, color_type, _, _, _ = struct.unpack(">IIBBBBB", data)
        return width, height, bit_depth, color_type


def main() -> int:
    check(PBXPROJ.exists(), "project.pbxproj is missing")
    if not PBXPROJ.exists():
        return finish()

    project_text = PBXPROJ.read_text(encoding="utf-8")
    check("objectVersion = 56;" in project_text, "Xcode project format should be objectVersion 56")

    # Every object ID is defined once at two-tab indentation.
    object_ids = re.findall(r"^\t\t([0-9A-F]{24})\b", project_text, re.M)
    check(len(object_ids) >= 40, "unexpectedly few objects in pbxproj")
    check(len(object_ids) == len(set(object_ids)), "duplicate object IDs in pbxproj")
    check(project_text.count("{") == project_text.count("}"), "unbalanced braces in pbxproj")

    swift_files = sorted(SOURCE_ROOT.rglob("*.swift"))
    check(len(swift_files) == 14, f"expected 14 Swift files, found {len(swift_files)}")

    sources_section = section(project_text, "PBXSourcesBuildPhase")
    source_names = set(re.findall(r"/\* (.+?) in Sources \*/", sources_section))
    expected_source_names = {path.name for path in swift_files}
    check(sources_section != "", "PBXSourcesBuildPhase is missing")
    check(source_names == expected_source_names, f"Sources phase does not match Swift files: {sorted(source_names ^ expected_source_names)}")
    check(len(source_names) == len(swift_files), "duplicate entries in Sources phase")

    for swift_file in swift_files:
        check(f"/* {swift_file.name} in Sources */" in project_text, f"missing build file for {swift_file.name}")
        check(f'path = "{swift_file.name}";' in project_text, f"missing file reference for {swift_file.name}")

    resources_section = section(project_text, "PBXResourcesBuildPhase")
    resource_names = set(re.findall(r"/\* (.+?) in Resources \*/", resources_section))
    check(
        resource_names == {"Assets.xcassets", "PrivacyInfo.xcprivacy"},
        f"unexpected Resources phase contents: {sorted(resource_names)}",
    )
    check("Info.plist in Resources" not in project_text, "Info.plist must not be copied as a resource")

    framework_section = section(project_text, "PBXFrameworksBuildPhase")
    check(framework_section != "", "PBXFrameworksBuildPhase is missing")
    check("PBXNativeTarget" in project_text and "com.apple.product-type.application" in project_text, "native app target is missing")

    target_match = re.search(
        r"/\* Begin PBXNativeTarget section \*/.*?^\t\t([0-9A-F]{24}) /\* AihuishouMulti \*/ = \{",
        project_text,
        re.S | re.M,
    )
    check(target_match is not None, "target AihuishouMulti not found")
    target_id = target_match.group(1) if target_match else ""

    scheme_path = PROJECT_DIR / "xcshareddata" / "xcschemes" / f"{PROJECT_NAME}.xcscheme"
    check(scheme_path.exists(), "shared scheme is missing")
    if scheme_path.exists():
        scheme_root = ET.parse(scheme_path).getroot()
        blueprint_ids = {element.attrib.get("BlueprintIdentifier") for element in scheme_root.iter("BuildableReference")}
        check(blueprint_ids == {target_id}, "scheme does not point at the app target")
        check(scheme_root.attrib.get("version") == "1.7", "unexpected scheme version")

    check(f'INFOPLIST_FILE = "{PROJECT_NAME}/Resources/Info.plist";' in project_text, "INFOPLIST_FILE is not wired")
    check('PRODUCT_BUNDLE_IDENTIFIER = "com.example.aihuishoumulti";' in project_text, "placeholder bundle ID missing")
    check('TARGETED_DEVICE_FAMILY = "1,2";' in project_text, "app must support iPhone and iPad")
    check("IPHONEOS_DEPLOYMENT_TARGET = 17.0;" in project_text, "deployment target must be iOS 17.0")
    check("GENERATE_INFOPLIST_FILE = NO;" in project_text, "the explicit Info.plist must be used")
    check("CODE_SIGN_STYLE = Automatic;" in project_text, "automatic signing is expected to be preconfigured")
    check('SWIFT_VERSION = 5.0;' in project_text, "Swift 5 language mode is expected")

    # Info.plist
    info_path = SOURCE_ROOT / "Resources" / "Info.plist"
    check(info_path.exists(), "Info.plist is missing")
    if info_path.exists():
        info = plistlib.loads(info_path.read_bytes())
        check(info.get("CFBundleDisplayName") == "爱回收多开", "display name should be 爱回收多开")
        check(info.get("CFBundleIdentifier") == "$(PRODUCT_BUNDLE_IDENTIFIER)", "bundle identifier should use the build setting")
        check(info.get("CFBundlePackageType") == "APPL", "CFBundlePackageType should be APPL")
        check("二维码" in info.get("NSCameraUsageDescription", ""), "camera usage description is missing")
        check(info.get("ITSAppUsesNonExemptEncryption") is False, "export compliance flag should be false")
        check(info.get("UIUserInterfaceStyle") == "Light", "the designed light appearance should be explicit")

        scene_manifest = info.get("UIApplicationSceneManifest", {})
        check(isinstance(scene_manifest, dict), "UIApplicationSceneManifest missing")
        check(scene_manifest.get("UIApplicationSupportsMultipleScenes") is True, "multi-window scenes must be enabled")
        check("UISceneConfigurations" in scene_manifest, "UISceneConfigurations missing")
        check(info.get("UIRequiresFullScreen") is not True, "UIRequiresFullScreen blocks iPad multi-window use")

        transport = info.get("NSAppTransportSecurity", {})
        check(transport.get("NSAllowsArbitraryLoadsInWebContent") is True, "web content should be allowed to follow http links")

        launch = info.get("UILaunchScreen", {})
        check(launch.get("UIColorName") == "LaunchBackground", "launch background colour is not wired")
        check((ASSETS / "LaunchBackground.colorset" / "Contents.json").exists(), "LaunchBackground colour set is missing")

        phone = info.get("UISupportedInterfaceOrientations", [])
        ipad = info.get("UISupportedInterfaceOrientations~ipad", [])
        check({"UIInterfaceOrientationPortrait", "UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight"} <= set(phone), "iPhone orientation support is incomplete")
        check(len(ipad) == 4 and "UIInterfaceOrientationPortraitUpsideDown" in ipad, "iPad must support all four orientations for multitasking")

    privacy_path = SOURCE_ROOT / "Resources" / "PrivacyInfo.xcprivacy"
    check(privacy_path.exists(), "PrivacyInfo.xcprivacy is missing")
    if privacy_path.exists():
        privacy = plistlib.loads(privacy_path.read_bytes())
        check(privacy.get("NSPrivacyTracking") is False, "privacy manifest must declare no tracking")
        check(privacy.get("NSPrivacyCollectedDataTypes") == [], "privacy manifest should declare no collection")
        access_types = privacy.get("NSPrivacyAccessedAPITypes", [])
        user_defaults = [item for item in access_types if item.get("NSPrivacyAccessedAPIType") == "NSPrivacyAccessedAPICategoryUserDefaults"]
        check(bool(user_defaults), "UserDefaults required-reason API is not declared")
        if user_defaults:
            check("CA92.1" in user_defaults[0].get("NSPrivacyAccessedAPITypeReasons", []), "UserDefaults reason CA92.1 is missing")

    # Asset catalog JSON and images.
    for contents in sorted(ASSETS.rglob("Contents.json")):
        try:
            json.loads(contents.read_text(encoding="utf-8"))
        except json.JSONDecodeError as error:
            errors.append(f"invalid JSON: {contents}: {error}")

    app_icon_dir = ASSETS / "AppIcon.appiconset"
    app_icon_json = json.loads((app_icon_dir / "Contents.json").read_text(encoding="utf-8"))
    app_icon_files = [image for image in app_icon_json.get("images", []) if image.get("filename")]
    check(len(app_icon_files) == 1, "AppIcon should use the single 1024x1024 iOS icon")
    if app_icon_files:
        image = app_icon_files[0]
        check(image.get("platform") == "ios" and image.get("size") == "1024x1024", "AppIcon entry should be an iOS 1024 icon")
        icon_path = app_icon_dir / image["filename"]
        check(icon_path.exists(), "AppIcon PNG is missing")
        if icon_path.exists():
            try:
                width, height, depth, color_type = png_header(icon_path)
                check((width, height) == (1024, 1024), f"AppIcon should be 1024x1024, got {width}x{height}")
                check(depth == 8 and color_type == 2, f"AppIcon should be 8-bit RGB without alpha, got depth={depth}, type={color_type}")
            except ValueError as error:
                errors.append(str(error))

    brand_dir = ASSETS / "BrandMark.imageset"
    brand_json = json.loads((brand_dir / "Contents.json").read_text(encoding="utf-8"))
    brand_files = {image.get("scale"): image.get("filename") for image in brand_json.get("images", [])}
    check(set(brand_files) == {"1x", "2x", "3x"}, "BrandMark should provide 1x, 2x and 3x files")
    for scale, expected in (("1x", 120), ("2x", 240), ("3x", 360)):
        filename = brand_files.get(scale, "")
        path = brand_dir / filename
        check(path.exists(), f"BrandMark {scale} PNG is missing")
        if path.exists():
            try:
                width, height, _, color_type = png_header(path)
                check((width, height) == (expected, expected), f"BrandMark {scale} should be {expected}px square")
                check(color_type == 2, f"BrandMark {scale} should be opaque RGB")
            except ValueError as error:
                errors.append(str(error))

    check((ASSETS / "AccentColor.colorset" / "Contents.json").exists(), "AccentColor colour set is missing")

    # Deliverable files that the README/CI depend on.
    for relative in (
        "README.md",
        "scripts/build-unsigned-ipa.sh",
        ".github/workflows/build-ios.yml",
    ):
        check((ROOT / relative).exists(), f"missing deliverable file: {relative}")

    # No unfinished placeholders should be visible in shipped source.
    for swift_file in swift_files:
        content = swift_file.read_text(encoding="utf-8")
        check("TODO" not in content and "FIXME" not in content, f"unfinished marker in {swift_file.name}")
        check("fatalError(" not in content, f"fatalError in {swift_file.name}")

    return finish()


def finish() -> int:
    if errors:
        print(f"FAILED: {len(errors)} problem(s) after {checks} checks")
        for error in errors:
            print(f"  - {error}")
        return 1
    print(f"OK: {checks} checks passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
