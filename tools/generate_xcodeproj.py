#!/usr/bin/env python3
"""Generates the checked-in AihuishouMulti.xcodeproj from the files on disk.

This avoids hand-edited UUID mistakes. Run it again after adding or removing
Swift files under AihuishouMulti/.
"""

from __future__ import annotations

import hashlib
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PROJECT_DIR = ROOT / "AihuishouMulti.xcodeproj"
PRODUCT_NAME = "AihuishouMulti"
BUNDLE_ID = "com.example.aihuishoumulti"

SOURCE_GROUPS = ["App", "Browser", "Models", "Profiles", "Scanner", "Utilities"]
RESOURCE_FILES = ["Assets.xcassets", "Info.plist", "PrivacyInfo.xcprivacy"]
BUILT_RESOURCES = {"Assets.xcassets", "PrivacyInfo.xcprivacy"}


def uid(key: str) -> str:
    return hashlib.md5(key.encode("utf-8")).hexdigest().upper()[:24]


def q(value: str) -> str:
    escaped = value.replace("\\", "\\\\").replace('"', '\\"')
    return f'"{escaped}"'


PROJECT_ID = uid("project")
MAIN_GROUP_ID = uid("group:main")
SOURCE_ROOT_GROUP_ID = uid("group:source-root")
PRODUCTS_GROUP_ID = uid("group:products")
TARGET_ID = uid("target")
PRODUCT_REF_ID = uid("product")
SOURCES_PHASE_ID = uid("phase:sources")
FRAMEWORKS_PHASE_ID = uid("phase:frameworks")
RESOURCES_PHASE_ID = uid("phase:resources")
PROJECT_CONFIG_LIST_ID = uid("configlist:project")
TARGET_CONFIG_LIST_ID = uid("configlist:target")
PROJECT_DEBUG_ID = uid("config:project:debug")
PROJECT_RELEASE_ID = uid("config:project:release")
TARGET_DEBUG_ID = uid("config:target:debug")
TARGET_RELEASE_ID = uid("config:target:release")


def build_settings(debug: bool, target: bool) -> list[str]:
    if not target:
        settings = [
            "ALWAYS_SEARCH_USER_PATHS = NO;",
            "CLANG_ANALYZER_NONNULL = YES;",
            "CLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;",
            "CLANG_CXX_LANGUAGE_STANDARD = \"gnu++20\";",
            "CLANG_ENABLE_MODULES = YES;",
            "CLANG_ENABLE_OBJC_ARC = YES;",
            "CLANG_ENABLE_OBJC_WEAK = YES;",
            "CLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;",
            "CLANG_WARN_BOOL_CONVERSION = YES;",
            "CLANG_WARN_COMMA = YES;",
            "CLANG_WARN_CONSTANT_CONVERSION = YES;",
            "CLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;",
            "CLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;",
            "CLANG_WARN_DOCUMENTATION_COMMENTS = YES;",
            "CLANG_WARN_EMPTY_BODY = YES;",
            "CLANG_WARN_ENUM_CONVERSION = YES;",
            "CLANG_WARN_INFINITE_RECURSION = YES;",
            "CLANG_WARN_INT_CONVERSION = YES;",
            "CLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;",
            "CLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF = YES;",
            "CLANG_WARN_OBJC_LITERAL_CONVERSION = YES;",
            "CLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;",
            "CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;",
            "CLANG_WARN_RANGE_LOOP_ANALYSIS = YES;",
            "CLANG_WARN_STRICT_PROTOTYPES = YES;",
            "CLANG_WARN_SUSPICIOUS_MOVE = YES;",
            "CLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;",
            "CLANG_WARN_UNREACHABLE_CODE = YES;",
            "CLANG_WARN__DUPLICATE_METHOD_MATCH = YES;",
            "COPY_PHASE_STRIP = NO;",
            "ENABLE_STRICT_OBJC_MSGSEND = YES;",
            "ENABLE_USER_SCRIPT_SANDBOXING = YES;",
            "GCC_C_LANGUAGE_STANDARD = gnu17;",
            "GCC_NO_COMMON_BLOCKS = YES;",
            "GCC_WARN_64_TO_32_BIT_CONVERSION = YES;",
            "GCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;",
            "GCC_WARN_UNDECLARED_SELECTOR = YES;",
            "GCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;",
            "GCC_WARN_UNUSED_FUNCTION = YES;",
            "GCC_WARN_UNUSED_VARIABLE = YES;",
            "IPHONEOS_DEPLOYMENT_TARGET = 17.0;",
            "LOCALIZATION_PREFERS_STRING_CATALOGS = YES;",
            "MTL_FAST_MATH = YES;",
            "SDKROOT = iphoneos;",
        ]
        if debug:
            settings += [
                "DEBUG_INFORMATION_FORMAT = dwarf;",
                "ENABLE_TESTABILITY = YES;",
                "GCC_DYNAMIC_NO_PIC = NO;",
                "GCC_OPTIMIZATION_LEVEL = 0;",
                "GCC_PREPROCESSOR_DEFINITIONS = (",
                "    \"DEBUG=1\",",
                "    \"$(inherited)\",",
                ");",
                "MTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;",
                "ONLY_ACTIVE_ARCH = YES;",
                "SWIFT_ACTIVE_COMPILATION_CONDITIONS = \"DEBUG $(inherited)\";",
                "SWIFT_OPTIMIZATION_LEVEL = \"-Onone\";",
            ]
        else:
            settings += [
                "DEBUG_INFORMATION_FORMAT = \"dwarf-with-dsym\";",
                "ENABLE_NS_ASSERTIONS = NO;",
                "SWIFT_COMPILATION_MODE = wholemodule;",
                "VALIDATE_PRODUCT = YES;",
            ]
        return settings

    return [
        "ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;",
        "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;",
        "CODE_SIGN_STYLE = Automatic;",
        "CURRENT_PROJECT_VERSION = 1;",
        "DEVELOPMENT_TEAM = \"\";",
        "ENABLE_PREVIEWS = YES;",
        "GENERATE_INFOPLIST_FILE = NO;",
        f"INFOPLIST_FILE = {q('AihuishouMulti/Resources/Info.plist')};",
        "IPHONEOS_DEPLOYMENT_TARGET = 17.0;",
        "LD_RUNPATH_SEARCH_PATHS = (",
        "    \"$(inherited)\",",
        "    \"@executable_path/Frameworks\",",
        ");",
        "MARKETING_VERSION = 1.0;",
        f"PRODUCT_BUNDLE_IDENTIFIER = {q(BUNDLE_ID)};",
        "PRODUCT_NAME = \"$(TARGET_NAME)\";",
        "SUPPORTED_PLATFORMS = \"iphoneos iphonesimulator\";",
        "SWIFT_EMIT_LOC_STRINGS = YES;",
        "SWIFT_STRICT_CONCURRENCY = minimal;",
        "SWIFT_VERSION = 5.0;",
        "TARGETED_DEVICE_FAMILY = \"1,2\";",
    ]


def render_configuration(config_id: str, name: str, settings: list[str]) -> str:
    body = "\n".join(f"\t\t\t\t{line}" for line in settings)
    return "\n".join(
        [
            f"\t\t{config_id} /* {name} */ = {{",
            "\t\t\tisa = XCBuildConfiguration;",
            "\t\t\tbuildSettings = {",
            body,
            "\t\t\t};",
            f"\t\t\tname = {name};",
            "\t\t};",
        ]
    )


def main() -> None:
    source_groups: dict[str, list[Path]] = {}
    for group in SOURCE_GROUPS:
        directory = ROOT / "AihuishouMulti" / group
        files = sorted(path for path in directory.iterdir() if path.suffix == ".swift")
        if not files:
            raise SystemExit(f"No Swift files found in {directory}")
        source_groups[group] = files

    resources_dir = ROOT / "AihuishouMulti" / "Resources"
    for resource in RESOURCE_FILES:
        if not (resources_dir / resource).exists():
            raise SystemExit(f"Missing resource: {resources_dir / resource}")

    build_files: list[str] = []
    file_refs: list[str] = []
    source_build_ids: list[str] = []
    resource_build_ids: list[str] = []
    def file_ref(file_id: str, name: str, file_type: str) -> str:
        return "\n".join(
            [
                f"\t\t{file_id} /* {name} */ = {{",
                "\t\t\tisa = PBXFileReference;",
                f"\t\t\tlastKnownFileType = {q(file_type)};",
                f"\t\t\tpath = {q(name)};",
                "\t\t\tsourceTree = \"<group>\";",
                "\t\t};",
            ]
        )

    for group in SOURCE_GROUPS:
        for file in source_groups[group]:
            file_id = uid(f"file:{group}/{file.name}")
            build_id = uid(f"build:{group}/{file.name}")
            file_refs.append(file_ref(file_id, file.name, "sourcecode.swift"))
            build_files.append(
                f"\t\t{build_id} /* {file.name} in Sources */ = {{isa = PBXBuildFile; fileRef = {file_id} /* {file.name} */; }};"
            )
            source_build_ids.append(build_id)

    group_sections: list[str] = []
    for group in SOURCE_GROUPS:
        group_id = uid(f"group:{group}")
        children = [(uid(f"file:{group}/{file.name}"), file.name) for file in source_groups[group]]
        group_sections.append(render_group(group_id, group, group, children))

    resource_children: list[tuple[str, str]] = []
    for name in RESOURCE_FILES:
        file_id = uid(f"resource:{name}")
        if name.endswith(".xcassets"):
            file_type = "folder.assetcatalog"
        elif name.endswith(".plist"):
            file_type = "text.plist.xml"
        else:
            file_type = "text.xml"
        file_refs.append(file_ref(file_id, name, file_type))
        resource_children.append((file_id, name))
        if name in BUILT_RESOURCES:
            build_id = uid(f"build:resource:{name}")
            build_files.append(
                f"\t\t{build_id} /* {name} in Resources */ = {{isa = PBXBuildFile; fileRef = {file_id} /* {name} */; }};"
            )
            resource_build_ids.append(build_id)

    group_sections.append(
        render_group(uid("group:Resources"), "Resources", "Resources", resource_children)
    )
    group_sections.append(
        render_group(
            SOURCE_ROOT_GROUP_ID,
            "AihuishouMulti",
            "AihuishouMulti",
            [(uid(f"group:{group}"), group) for group in SOURCE_GROUPS]
            + [(uid("group:Resources"), "Resources")],
        )
    )
    group_sections.append(
        "\n".join(
            [
                f"\t\t{PRODUCTS_GROUP_ID} /* Products */ = {{",
                "\t\t\tisa = PBXGroup;",
                "\t\t\tchildren = (",
                f"\t\t\t\t{PRODUCT_REF_ID} /* {PRODUCT_NAME}.app */,",
                "\t\t\t);",
                "\t\t\tname = Products;",
                "\t\t\tsourceTree = \"<group>\";",
                "\t\t};",
            ]
        )
    )
    group_sections.append(
        "\n".join(
            [
                f"\t\t{MAIN_GROUP_ID} = {{",
                "\t\t\tisa = PBXGroup;",
                "\t\t\tchildren = (",
                f"\t\t\t\t{SOURCE_ROOT_GROUP_ID} /* AihuishouMulti */,",
                f"\t\t\t\t{PRODUCTS_GROUP_ID} /* Products */,",
                "\t\t\t);",
                "\t\t\tsourceTree = \"<group>\";",
                "\t\t};",
            ]
        )
    )

    def phase(phase_id: str, phase_type: str, files: list[tuple[str, str]]) -> str:
        entries = "\n".join(f"\t\t\t\t{build_id} /* {name} */," for build_id, name in files)
        return "\n".join(
            [
                f"\t\t{phase_id} = {{",
                f"\t\t\tisa = {phase_type};",
                "\t\t\tbuildActionMask = 2147483647;",
                "\t\t\tfiles = (",
                entries,
                "\t\t\t);",
                "\t\t\trunOnlyForDeploymentPostprocessing = 0;",
                "\t\t};",
            ]
        )

    source_files = [
        (uid(f"build:{group}/{file.name}"), f"{file.name} in Sources")
        for group in SOURCE_GROUPS
        for file in source_groups[group]
    ]
    resource_files = [
        (uid(f"build:resource:{name}"), f"{name} in Resources") for name in RESOURCE_FILES if name in BUILT_RESOURCES
    ]

    pbxproj = "\n".join(
        [
            "// !$*UTF8*$!",
            "{",
            "\tarchiveVersion = 1;",
            "\tclasses = {",
            "\t};",
            "\tobjectVersion = 56;",
            "\tobjects = {",
            "",
            "/* Begin PBXBuildFile section */",
            *build_files,
            "/* End PBXBuildFile section */",
            "",
            "/* Begin PBXFileReference section */",
            f"\t\t{PRODUCT_REF_ID} /* {PRODUCT_NAME}.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = {PRODUCT_NAME}.app; sourceTree = BUILT_PRODUCTS_DIR; }};",
            *file_refs,
            "/* End PBXFileReference section */",
            "",
            "/* Begin PBXFrameworksBuildPhase section */",
            "\n".join(
                [
                    f"\t\t{FRAMEWORKS_PHASE_ID} /* Frameworks */ = {{",
                    "\t\t\tisa = PBXFrameworksBuildPhase;",
                    "\t\t\tbuildActionMask = 2147483647;",
                    "\t\t\tfiles = (",
                    "\t\t\t);",
                    "\t\t\trunOnlyForDeploymentPostprocessing = 0;",
                    "\t\t};",
                ]
            ),
            "/* End PBXFrameworksBuildPhase section */",
            "",
            "/* Begin PBXGroup section */",
            *group_sections,
            "/* End PBXGroup section */",
            "",
            "/* Begin PBXNativeTarget section */",
            "\n".join(
                [
                    f"\t\t{TARGET_ID} /* {PRODUCT_NAME} */ = {{",
                    "\t\t\tisa = PBXNativeTarget;",
                    f"\t\t\tbuildConfigurationList = {TARGET_CONFIG_LIST_ID} /* Build configuration list for PBXNativeTarget \"{PRODUCT_NAME}\" */;",
                    "\t\t\tbuildPhases = (",
                    f"\t\t\t\t{SOURCES_PHASE_ID} /* Sources */,",
                    f"\t\t\t\t{FRAMEWORKS_PHASE_ID} /* Frameworks */,",
                    f"\t\t\t\t{RESOURCES_PHASE_ID} /* Resources */,",
                    "\t\t\t);",
                    "\t\t\tbuildRules = (",
                    "\t\t\t);",
                    "\t\t\tdependencies = (",
                    "\t\t\t);",
                    f"\t\t\tname = {PRODUCT_NAME};",
                    f"\t\t\tproductName = {PRODUCT_NAME};",
                    f"\t\t\tproductReference = {PRODUCT_REF_ID} /* {PRODUCT_NAME}.app */;",
                    "\t\t\tproductType = \"com.apple.product-type.application\";",
                    "\t\t};",
                ]
            ),
            "/* End PBXNativeTarget section */",
            "",
            "/* Begin PBXProject section */",
            "\n".join(
                [
                    f"\t\t{PROJECT_ID} /* Project object */ = {{",
                    "\t\t\tisa = PBXProject;",
                    "\t\t\tattributes = {",
                    "\t\t\t\tBuildIndependentTargetsInParallel = 1;",
                    "\t\t\t\tLastSwiftUpdateCheck = 1500;",
                    "\t\t\t\tLastUpgradeCheck = 1500;",
                    "\t\t\t\tTargetAttributes = {",
                    f"\t\t\t\t\t{TARGET_ID} = {{",
                    "\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;",
                    "\t\t\t\t\t};",
                    "\t\t\t\t};",
                    "\t\t\t};",
                    f"\t\t\tbuildConfigurationList = {PROJECT_CONFIG_LIST_ID} /* Build configuration list for PBXProject \"{PRODUCT_NAME}\" */;",
                    "\t\t\tcompatibilityVersion = \"Xcode 14.0\";",
                    "\t\t\tdevelopmentRegion = en;",
                    "\t\t\thasScannedForEncodings = 0;",
                    "\t\t\tknownRegions = (",
                    "\t\t\t\ten,",
                    "\t\t\t\tBase,",
                    "\t\t\t\t\"zh-Hans\",",
                    "\t\t\t);",
                    f"\t\t\tmainGroup = {MAIN_GROUP_ID};",
                    f"\t\t\tproductRefGroup = {PRODUCTS_GROUP_ID} /* Products */;",
                    "\t\t\tprojectDirPath = \"\";",
                    "\t\t\tprojectRoot = \"\";",
                    "\t\t\ttargets = (",
                    f"\t\t\t\t{TARGET_ID} /* {PRODUCT_NAME} */,",
                    "\t\t\t);",
                    "\t\t};",
                ]
            ),
            "/* End PBXProject section */",
            "",
            "/* Begin PBXResourcesBuildPhase section */",
            phase(RESOURCES_PHASE_ID, "PBXResourcesBuildPhase", resource_files),
            "/* End PBXResourcesBuildPhase section */",
            "",
            "/* Begin PBXSourcesBuildPhase section */",
            phase(SOURCES_PHASE_ID, "PBXSourcesBuildPhase", source_files),
            "/* End PBXSourcesBuildPhase section */",
            "",
            "/* Begin XCBuildConfiguration section */",
            render_configuration(PROJECT_DEBUG_ID, "Debug", build_settings(True, False)),
            render_configuration(PROJECT_RELEASE_ID, "Release", build_settings(False, False)),
            render_configuration(TARGET_DEBUG_ID, "Debug", build_settings(True, True)),
            render_configuration(TARGET_RELEASE_ID, "Release", build_settings(False, True)),
            "/* End XCBuildConfiguration section */",
            "",
            "/* Begin XCConfigurationList section */",
            "\n".join(
                [
                    f"\t\t{PROJECT_CONFIG_LIST_ID} /* Build configuration list for PBXProject \"{PRODUCT_NAME}\" */ = {{",
                    "\t\t\tisa = XCConfigurationList;",
                    "\t\t\tbuildConfigurations = (",
                    f"\t\t\t\t{PROJECT_DEBUG_ID} /* Debug */,",
                    f"\t\t\t\t{PROJECT_RELEASE_ID} /* Release */,",
                    "\t\t\t);",
                    "\t\t\tdefaultConfigurationIsVisible = 0;",
                    "\t\t\tdefaultConfigurationName = Release;",
                    "\t\t};",
                ]
            ),
            "\n".join(
                [
                    f"\t\t{TARGET_CONFIG_LIST_ID} /* Build configuration list for PBXNativeTarget \"{PRODUCT_NAME}\" */ = {{",
                    "\t\t\tisa = XCConfigurationList;",
                    "\t\t\tbuildConfigurations = (",
                    f"\t\t\t\t{TARGET_DEBUG_ID} /* Debug */,",
                    f"\t\t\t\t{TARGET_RELEASE_ID} /* Release */,",
                    "\t\t\t);",
                    "\t\t\tdefaultConfigurationIsVisible = 0;",
                    "\t\t\tdefaultConfigurationName = Release;",
                    "\t\t};",
                ]
            ),
            "/* End XCConfigurationList section */",
            "\t};",
            f"\trootObject = {PROJECT_ID} /* Project object */;",
            "}",
            "",
        ]
    )

    (PROJECT_DIR / "xcshareddata" / "xcschemes").mkdir(parents=True, exist_ok=True)
    (PROJECT_DIR / "project.xcworkspace").mkdir(parents=True, exist_ok=True)
    (PROJECT_DIR / "project.pbxproj").write_text(pbxproj, encoding="utf-8", newline="\n")
    (PROJECT_DIR / "project.xcworkspace" / "contents.xcworkspacedata").write_text(
        "\n".join(
            [
                "<?xml version=\"1.0\" encoding=\"UTF-8\"?>",
                "<Workspace",
                "   version = \"1.0\">",
                "   <FileRef",
                "      location = \"self:\">",
                "   </FileRef>",
                "</Workspace>",
                "",
            ]
        ),
        encoding="utf-8",
        newline="\n",
    )
    (PROJECT_DIR / "xcshareddata" / "xcschemes" / f"{PRODUCT_NAME}.xcscheme").write_text(
        render_scheme(), encoding="utf-8", newline="\n"
    )

    print(f"Wrote {PROJECT_DIR}")
    print(f"Swift sources: {sum(len(files) for files in source_groups.values())}")
    print(f"Target: {PRODUCT_NAME} ({TARGET_ID})")


def render_group(
    group_id: str,
    comment: str,
    path: str,
    children: list[tuple[str, str]],
) -> str:
    lines = [f"\t\t{group_id} /* {comment} */ = {{", "\t\t\tisa = PBXGroup;", "\t\t\tchildren = ("]
    for child_id, child_name in children:
        lines.append(f"\t\t\t\t{child_id} /* {child_name} */,")
    lines += ["\t\t\t);", f"\t\t\tpath = {q(path)};", "\t\t\tsourceTree = \"<group>\";", "\t\t};"]
    return "\n".join(lines)


def render_scheme() -> str:
    reference = (
        f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{TARGET_ID}" '
        f'BuildableName="{PRODUCT_NAME}.app" BlueprintName="{PRODUCT_NAME}" '
        f'ReferencedContainer="container:{PRODUCT_NAME}.xcodeproj"/>'
    )
    return "\n".join(
        [
            '<?xml version="1.0" encoding="UTF-8"?>',
            '<Scheme LastUpgradeVersion="1500" version="1.7">',
            '   <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES" buildArchitectures="Automatic">',
            "      <BuildActionEntries>",
            '         <BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">',
            f"            {reference}",
            "         </BuildActionEntry>",
            "      </BuildActionEntries>",
            "   </BuildAction>",
            '   <TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES">',
            "   </TestAction>",
            '   <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES">',
            '      <BuildableProductRunnable runnableDebuggingMode="0">',
            f"         {reference}",
            "      </BuildableProductRunnable>",
            "   </LaunchAction>",
            '   <ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES">',
            '      <BuildableProductRunnable runnableDebuggingMode="0">',
            f"         {reference}",
            "      </BuildableProductRunnable>",
            "   </ProfileAction>",
            '   <AnalyzeAction buildConfiguration="Debug">',
            "   </AnalyzeAction>",
            '   <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES">',
            "   </ArchiveAction>",
            "</Scheme>",
            "",
        ]
    )


if __name__ == "__main__":
    main()
