#!/usr/bin/env python3
"""Generate MinibotApp.xcodeproj depending on local MinibotClient SPM."""

from __future__ import annotations

import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
APP_DIR = ROOT / "MinibotApp"
PROJECT_DIR = APP_DIR / "MinibotApp.xcodeproj"


def uid() -> str:
    return uuid.uuid4().hex[:24].upper()


APP_SOURCES = sorted(
    str(p.relative_to(APP_DIR)) for p in (APP_DIR / "MinibotApp").rglob("*.swift")
)

PBX_PROJECT = uid()
PBX_TARGET = uid()
PBX_SOURCES_PHASE = uid()
PBX_RESOURCES_PHASE = uid()
PBX_FRAMEWORKS_PHASE = uid()
PBX_PROJECT_CONFIG_LIST = uid()
PBX_TARGET_CONFIG_LIST = uid()
PBX_DEBUG_PROJECT = uid()
PBX_RELEASE_PROJECT = uid()
PBX_DEBUG_TARGET = uid()
PBX_RELEASE_TARGET = uid()
PBX_MAIN_GROUP = uid()
PBX_PRODUCTS_GROUP = uid()
PBX_APP_GROUP = uid()
PBX_PRODUCT_REF = uid()
PBX_PACKAGE_REF = uid()
PBX_PACKAGE_PRODUCT = uid()
PBX_MARKDOWN_PACKAGE_REF = uid()
PBX_MARKDOWN_PACKAGE_PRODUCT = uid()
PBX_ASSET_REF = uid()
PBX_INFO_REF = uid()
PBX_FRAMEWORK_BUILD = uid()
PBX_MARKDOWN_FRAMEWORK_BUILD = uid()
PBX_ASSET_BUILD = uid()
FEATURES_GROUP = uid()
SESSIONS_GROUP = uid()
CHAT_GROUP = uid()
AI_ELEMENTS_GROUP = uid()
SETTINGS_GROUP = uid()
DEVICES_GROUP = uid()
AUTH_GROUP = uid()
SERVICES_GROUP = uid()
THEME_GROUP = uid()

SOURCE_REFS = {path: uid() for path in APP_SOURCES}
SOURCE_BUILD = {path: uid() for path in APP_SOURCES}

by_dir: dict[str, list[str]] = {}
for path in APP_SOURCES:
    by_dir.setdefault(str(Path(path).parent), []).append(path)

L: list[str] = []
a = L.append

a("// !$*UTF8*$!")
a("{")
a("\tarchiveVersion = 1;")
a("\tclasses = {};")
a("\tobjectVersion = 56;")
a("\tobjects = {")
a("")
a("/* Begin PBXBuildFile section */")
for path in APP_SOURCES:
    name = Path(path).name
    a(
        f"\t\t{SOURCE_BUILD[path]} /* {name} in Sources */ = "
        f"{{isa = PBXBuildFile; fileRef = {SOURCE_REFS[path]} /* {name} */; }};"
    )
a(
    f"\t\t{PBX_ASSET_BUILD} /* Assets.xcassets in Resources */ = "
    f"{{isa = PBXBuildFile; fileRef = {PBX_ASSET_REF} /* Assets.xcassets */; }};"
)
a(
    f"\t\t{PBX_FRAMEWORK_BUILD} /* MinibotClient in Frameworks */ = "
    f"{{isa = PBXBuildFile; productRef = {PBX_PACKAGE_PRODUCT} /* MinibotClient */; }};"
)
a(
    f"\t\t{PBX_MARKDOWN_FRAMEWORK_BUILD} /* MarkdownUI in Frameworks */ = "
    f"{{isa = PBXBuildFile; productRef = {PBX_MARKDOWN_PACKAGE_PRODUCT} /* MarkdownUI */; }};"
)
a("/* End PBXBuildFile section */")
a("")
a("/* Begin PBXFileReference section */")
a(
    f"\t\t{PBX_PRODUCT_REF} /* MinibotApp.app */ = "
    "{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; "
    'path = MinibotApp.app; sourceTree = BUILT_PRODUCTS_DIR; };'
)
for path in APP_SOURCES:
    name = Path(path).name
    a(
        f"\t\t{SOURCE_REFS[path]} /* {name} */ = "
        f'{{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {name}; sourceTree = "<group>"; }};'
    )
a(
    f"\t\t{PBX_ASSET_REF} /* Assets.xcassets */ = "
    '{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = "<group>"; };'
)
a(
    f"\t\t{PBX_INFO_REF} /* Info.plist */ = "
    '{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = "<group>"; };'
)
a("/* End PBXFileReference section */")
a("")
a("/* Begin PBXFrameworksBuildPhase section */")
a(f"\t\t{PBX_FRAMEWORKS_PHASE} /* Frameworks */ = {{")
a("\t\t\tisa = PBXFrameworksBuildPhase;")
a("\t\t\tbuildActionMask = 2147483647;")
a("\t\t\tfiles = (")
a(f"\t\t\t\t{PBX_FRAMEWORK_BUILD} /* MinibotClient in Frameworks */,")
a(f"\t\t\t\t{PBX_MARKDOWN_FRAMEWORK_BUILD} /* MarkdownUI in Frameworks */,")
a("\t\t\t);")
a("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
a("\t\t};")
a("/* End PBXFrameworksBuildPhase section */")
a("")
a("/* Begin PBXGroup section */")
a(f"\t\t{PBX_MAIN_GROUP} = {{")
a("\t\t\tisa = PBXGroup;")
a("\t\t\tchildren = (")
a(f"\t\t\t\t{PBX_APP_GROUP} /* MinibotApp */,")
a(f"\t\t\t\t{PBX_PRODUCTS_GROUP} /* Products */,")
a("\t\t\t);")
a('\t\t\tsourceTree = "<group>";')
a("\t\t};")
a(f"\t\t{PBX_PRODUCTS_GROUP} /* Products */ = {{")
a("\t\t\tisa = PBXGroup;")
a("\t\t\tchildren = (")
a(f"\t\t\t\t{PBX_PRODUCT_REF} /* MinibotApp.app */,")
a("\t\t\t);")
a("\t\t\tname = Products;")
a('\t\t\tsourceTree = "<group>";')
a("\t\t};")
a(f"\t\t{PBX_APP_GROUP} /* MinibotApp */ = {{")
a("\t\t\tisa = PBXGroup;")
a("\t\t\tchildren = (")
for path in by_dir.get("MinibotApp", []):
    a(f"\t\t\t\t{SOURCE_REFS[path]} /* {Path(path).name} */,")
a(f"\t\t\t\t{FEATURES_GROUP} /* Features */,")
a(f"\t\t\t\t{SERVICES_GROUP} /* Services */,")
a(f"\t\t\t\t{THEME_GROUP} /* Theme */,")
a(f"\t\t\t\t{PBX_ASSET_REF} /* Assets.xcassets */,")
a(f"\t\t\t\t{PBX_INFO_REF} /* Info.plist */,")
a("\t\t\t);")
a("\t\t\tpath = MinibotApp;")
a('\t\t\tsourceTree = "<group>";')
a("\t\t};")
a(f"\t\t{FEATURES_GROUP} /* Features */ = {{")
a("\t\t\tisa = PBXGroup;")
a("\t\t\tchildren = (")
a(f"\t\t\t\t{SESSIONS_GROUP} /* Sessions */,")
a(f"\t\t\t\t{DEVICES_GROUP} /* Devices */,")
a(f"\t\t\t\t{CHAT_GROUP} /* Chat */,")
a(f"\t\t\t\t{AUTH_GROUP} /* Auth */,")
a(f"\t\t\t\t{SETTINGS_GROUP} /* Settings */,")
a("\t\t\t);")
a("\t\t\tpath = Features;")
a('\t\t\tsourceTree = "<group>";')
a("\t\t};")
for group_id, name, dir_key, extra_children in [
    (SESSIONS_GROUP, "Sessions", "MinibotApp/Features/Sessions", ()),
    (DEVICES_GROUP, "Devices", "MinibotApp/Features/Devices", ()),
    (CHAT_GROUP, "Chat", "MinibotApp/Features/Chat", ((AI_ELEMENTS_GROUP, "AIElements"),)),
    (AI_ELEMENTS_GROUP, "AIElements", "MinibotApp/Features/Chat/AIElements", ()),
    (AUTH_GROUP, "Auth", "MinibotApp/Features/Auth", ()),
    (SETTINGS_GROUP, "Settings", "MinibotApp/Features/Settings", ()),
    (SERVICES_GROUP, "Services", "MinibotApp/Services", ()),
    (THEME_GROUP, "Theme", "MinibotApp/Theme", ()),
]:
    a(f"\t\t{group_id} /* {name} */ = {{")
    a("\t\t\tisa = PBXGroup;")
    a("\t\t\tchildren = (")
    for path in by_dir.get(dir_key, []):
        a(f"\t\t\t\t{SOURCE_REFS[path]} /* {Path(path).name} */,")
    for child_id, child_name in extra_children:
        a(f"\t\t\t\t{child_id} /* {child_name} */,")
    a("\t\t\t);")
    a(f"\t\t\tpath = {name};")
    a('\t\t\tsourceTree = "<group>";')
    a("\t\t};")
a("/* End PBXGroup section */")
a("")
a("/* Begin PBXNativeTarget section */")
a(f"\t\t{PBX_TARGET} /* MinibotApp */ = {{")
a("\t\t\tisa = PBXNativeTarget;")
a(
    f'\t\t\tbuildConfigurationList = {PBX_TARGET_CONFIG_LIST} /* Build configuration list for PBXNativeTarget "MinibotApp" */;'
)
a("\t\t\tbuildPhases = (")
a(f"\t\t\t\t{PBX_SOURCES_PHASE} /* Sources */,")
a(f"\t\t\t\t{PBX_FRAMEWORKS_PHASE} /* Frameworks */,")
a(f"\t\t\t\t{PBX_RESOURCES_PHASE} /* Resources */,")
a("\t\t\t);")
a("\t\t\tbuildRules = (")
a("\t\t\t);")
a("\t\t\tdependencies = (")
a("\t\t\t);")
a("\t\t\tname = MinibotApp;")
a("\t\t\tpackageProductDependencies = (")
a(f"\t\t\t\t{PBX_PACKAGE_PRODUCT} /* MinibotClient */,")
a(f"\t\t\t\t{PBX_MARKDOWN_PACKAGE_PRODUCT} /* MarkdownUI */,")
a("\t\t\t);")
a("\t\t\tproductName = MinibotApp;")
a(f"\t\t\tproductReference = {PBX_PRODUCT_REF} /* MinibotApp.app */;")
a('\t\t\tproductType = "com.apple.product-type.application";')
a("\t\t};")
a("/* End PBXNativeTarget section */")
a("")
a("/* Begin PBXProject section */")
a(f"\t\t{PBX_PROJECT} /* Project object */ = {{")
a("\t\t\tisa = PBXProject;")
a("\t\t\tattributes = {")
a("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
a("\t\t\t\tLastSwiftUpdateCheck = 1600;")
a("\t\t\t\tLastUpgradeCheck = 1600;")
a("\t\t\t};")
a(
    f'\t\t\tbuildConfigurationList = {PBX_PROJECT_CONFIG_LIST} /* Build configuration list for PBXProject "MinibotApp" */;'
)
a('\t\t\tcompatibilityVersion = "Xcode 14.0";')
a("\t\t\tdevelopmentRegion = en;")
a("\t\t\thasScannedForEncodings = 0;")
a("\t\t\tknownRegions = (")
a("\t\t\t\ten,")
a("\t\t\t\tBase,")
a("\t\t\t);")
a(f"\t\t\tmainGroup = {PBX_MAIN_GROUP};")
a("\t\t\tpackageReferences = (")
a(f'\t\t\t\t{PBX_PACKAGE_REF} /* XCLocalSwiftPackageReference "../MinibotClient" */,')
a(
    f'\t\t\t\t{PBX_MARKDOWN_PACKAGE_REF} /* XCLocalSwiftPackageReference "../Vendor/swift-markdown-ui" */,'
)
a("\t\t\t);")
a(f"\t\t\tproductRefGroup = {PBX_PRODUCTS_GROUP} /* Products */;")
a('\t\t\tprojectDirPath = "";')
a('\t\t\tprojectRoot = "";')
a("\t\t\ttargets = (")
a(f"\t\t\t\t{PBX_TARGET} /* MinibotApp */,")
a("\t\t\t);")
a("\t\t};")
a("/* End PBXProject section */")
a("")
a("/* Begin PBXResourcesBuildPhase section */")
a(f"\t\t{PBX_RESOURCES_PHASE} /* Resources */ = {{")
a("\t\t\tisa = PBXResourcesBuildPhase;")
a("\t\t\tbuildActionMask = 2147483647;")
a("\t\t\tfiles = (")
a(f"\t\t\t\t{PBX_ASSET_BUILD} /* Assets.xcassets in Resources */,")
a("\t\t\t);")
a("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
a("\t\t};")
a("/* End PBXResourcesBuildPhase section */")
a("")
a("/* Begin PBXSourcesBuildPhase section */")
a(f"\t\t{PBX_SOURCES_PHASE} /* Sources */ = {{")
a("\t\t\tisa = PBXSourcesBuildPhase;")
a("\t\t\tbuildActionMask = 2147483647;")
a("\t\t\tfiles = (")
for path in APP_SOURCES:
    a(f"\t\t\t\t{SOURCE_BUILD[path]} /* {Path(path).name} in Sources */,")
a("\t\t\t);")
a("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
a("\t\t};")
a("/* End PBXSourcesBuildPhase section */")
a("")
a("/* Begin XCBuildConfiguration section */")
for cfg_id, name, debug in [
    (PBX_DEBUG_PROJECT, "Debug", True),
    (PBX_RELEASE_PROJECT, "Release", False),
]:
    a(f"\t\t{cfg_id} /* {name} */ = {{")
    a("\t\t\tisa = XCBuildConfiguration;")
    a("\t\t\tbuildSettings = {")
    a("\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;")
    a("\t\t\t\tCLANG_ENABLE_MODULES = YES;")
    a("\t\t\t\tCOPY_PHASE_STRIP = NO;")
    a('\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;')
    a("\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;")
    a('\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;')
    a(f'\t\t\t\tONLY_ACTIVE_ARCH = {"YES" if debug else "NO"};')
    a("\t\t\t\tSDKROOT = iphoneos;")
    a("\t\t\t\tSWIFT_VERSION = 5.0;")
    if debug:
        a("\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;")
        a('\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";')
    else:
        a("\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;")
    a("\t\t\t};")
    a(f"\t\t\tname = {name};")
    a("\t\t};")

for cfg_id, name in [(PBX_DEBUG_TARGET, "Debug"), (PBX_RELEASE_TARGET, "Release")]:
    a(f"\t\t{cfg_id} /* {name} */ = {{")
    a("\t\t\tisa = XCBuildConfiguration;")
    a("\t\t\tbuildSettings = {")
    a("\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;")
    a("\t\t\t\tCODE_SIGN_STYLE = Automatic;")
    a("\t\t\t\tCURRENT_PROJECT_VERSION = 1;")
    a("\t\t\t\tENABLE_PREVIEWS = YES;")
    a("\t\t\t\tGENERATE_INFOPLIST_FILE = NO;")
    a("\t\t\t\tINFOPLIST_FILE = MinibotApp/Info.plist;")
    a("\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (")
    a('\t\t\t\t\t"$(inherited)",')
    a('\t\t\t\t\t"@executable_path/Frameworks",')
    a("\t\t\t\t);")
    a("\t\t\t\tMARKETING_VERSION = 0.1.0;")
    a("\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = me.liuyidi.minibot.app;")
    a('\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";')
    a('\t\t\t\tSUPPORTED_PLATFORMS = "iphoneos iphonesimulator";')
    a("\t\t\t\tSUPPORTS_MACCATALYST = NO;")
    a("\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;")
    a("\t\t\t\tSWIFT_VERSION = 5.0;")
    a('\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";')
    a("\t\t\t};")
    a(f"\t\t\tname = {name};")
    a("\t\t};")
a("/* End XCBuildConfiguration section */")
a("")
a("/* Begin XCConfigurationList section */")
a(f'\t\t{PBX_PROJECT_CONFIG_LIST} /* Build configuration list for PBXProject "MinibotApp" */ = {{')
a("\t\t\tisa = XCConfigurationList;")
a("\t\t\tbuildConfigurations = (")
a(f"\t\t\t\t{PBX_DEBUG_PROJECT} /* Debug */,")
a(f"\t\t\t\t{PBX_RELEASE_PROJECT} /* Release */,")
a("\t\t\t);")
a("\t\t\tdefaultConfigurationIsVisible = 0;")
a("\t\t\tdefaultConfigurationName = Release;")
a("\t\t};")
a(f'\t\t{PBX_TARGET_CONFIG_LIST} /* Build configuration list for PBXNativeTarget "MinibotApp" */ = {{')
a("\t\t\tisa = XCConfigurationList;")
a("\t\t\tbuildConfigurations = (")
a(f"\t\t\t\t{PBX_DEBUG_TARGET} /* Debug */,")
a(f"\t\t\t\t{PBX_RELEASE_TARGET} /* Release */,")
a("\t\t\t);")
a("\t\t\tdefaultConfigurationIsVisible = 0;")
a("\t\t\tdefaultConfigurationName = Release;")
a("\t\t};")
a("/* End XCConfigurationList section */")
a("")
a("/* Begin XCLocalSwiftPackageReference section */")
a(f'\t\t{PBX_PACKAGE_REF} /* XCLocalSwiftPackageReference "../MinibotClient" */ = {{')
a("\t\t\tisa = XCLocalSwiftPackageReference;")
a('\t\t\trelativePath = ../MinibotClient;')
a("\t\t};")
a(
    f'\t\t{PBX_MARKDOWN_PACKAGE_REF} /* XCLocalSwiftPackageReference "../Vendor/swift-markdown-ui" */ = {{'
)
a("\t\t\tisa = XCLocalSwiftPackageReference;")
a('\t\t\trelativePath = ../Vendor/swift-markdown-ui;')
a("\t\t};")
a("/* End XCLocalSwiftPackageReference section */")
a("")
a("/* Begin XCSwiftPackageProductDependency section */")
a(f"\t\t{PBX_PACKAGE_PRODUCT} /* MinibotClient */ = {{")
a("\t\t\tisa = XCSwiftPackageProductDependency;")
a(f'\t\t\tpackage = {PBX_PACKAGE_REF} /* XCLocalSwiftPackageReference "../MinibotClient" */;')
a("\t\t\tproductName = MinibotClient;")
a("\t\t};")
a(f"\t\t{PBX_MARKDOWN_PACKAGE_PRODUCT} /* MarkdownUI */ = {{")
a("\t\t\tisa = XCSwiftPackageProductDependency;")
a(
    f'\t\t\tpackage = {PBX_MARKDOWN_PACKAGE_REF} /* XCLocalSwiftPackageReference "../Vendor/swift-markdown-ui" */;'
)
a("\t\t\tproductName = MarkdownUI;")
a("\t\t};")
a("/* End XCSwiftPackageProductDependency section */")
a("\t};")
a(f"\trootObject = {PBX_PROJECT} /* Project object */;")
a("}")

PROJECT_DIR.mkdir(parents=True, exist_ok=True)
pbx = PROJECT_DIR / "project.pbxproj"
pbx.write_text("\n".join(L) + "\n", encoding="utf-8")
ws = PROJECT_DIR / "project.xcworkspace"
ws.mkdir(exist_ok=True)
(ws / "contents.xcworkspacedata").write_text(
    """<?xml version="1.0" encoding="UTF-8"?>
<Workspace
   version = "1.0">
   <FileRef
      location = "self:">
   </FileRef>
</Workspace>
""",
    encoding="utf-8",
)
# Shared scheme (needed for xcodebuild -scheme)
import re
tid_m = re.search(r"([A-F0-9]{24}) /\* MinibotApp \*/ = \{\s*isa = PBXNativeTarget", pbx.read_text())
tid = tid_m.group(1) if tid_m else PBX_TARGET
scheme_dir = PROJECT_DIR / "xcshareddata" / "xcschemes"
scheme_dir.mkdir(parents=True, exist_ok=True)
(scheme_dir / "MinibotApp.xcscheme").write_text(f"""<?xml version=\"1.0\" encoding=\"UTF-8\"?>
<Scheme LastUpgradeVersion = \"1600\" version = \"1.7\">
   <BuildAction parallelizeBuildables = \"YES\" buildImplicitDependencies = \"YES\">
      <BuildActionEntries>
         <BuildActionEntry buildForTesting = \"YES\" buildForRunning = \"YES\" buildForProfiling = \"YES\" buildForArchiving = \"YES\" buildForAnalyzing = \"YES\">
            <BuildableReference BuildableIdentifier = \"primary\" BlueprintIdentifier = \"{tid}\" BuildableName = \"MinibotApp.app\" BlueprintName = \"MinibotApp\" ReferencedContainer = \"container:MinibotApp.xcodeproj\">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <LaunchAction buildConfiguration = \"Debug\" selectedDebuggerIdentifier = \"Xcode.DebuggerFoundation.Debugger.LLDB\" selectedLauncherIdentifier = \"Xcode.DebuggerFoundation.Launcher.LLDB\" launchStyle = \"0\" useCustomWorkingDirectory = \"NO\" ignoresPersistentStateOnLaunch = \"NO\" debugDocumentVersioning = \"YES\" debugServiceExtension = \"internal\" allowLocationSimulation = \"YES\">
      <BuildableProductRunnable runnableDebuggingMode = \"0\">
         <BuildableReference BuildableIdentifier = \"primary\" BlueprintIdentifier = \"{tid}\" BuildableName = \"MinibotApp.app\" BlueprintName = \"MinibotApp\" ReferencedContainer = \"container:MinibotApp.xcodeproj\">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction buildConfiguration = \"Release\" shouldUseLaunchSchemeArgsEnv = \"YES\" savedToolIdentifier = \"\" useCustomWorkingDirectory = \"NO\" debugDocumentVersioning = \"YES\">
      <BuildableProductRunnable runnableDebuggingMode = \"0\">
         <BuildableReference BuildableIdentifier = \"primary\" BlueprintIdentifier = \"{tid}\" BuildableName = \"MinibotApp.app\" BlueprintName = \"MinibotApp\" ReferencedContainer = \"container:MinibotApp.xcodeproj\">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction buildConfiguration = \"Debug\"></AnalyzeAction>
   <ArchiveAction buildConfiguration = \"Release\" revealArchiveInOrganizer = \"YES\"></ArchiveAction>
</Scheme>
""", encoding="utf-8")

print(f"Wrote {pbx} ({len(APP_SOURCES)} sources)")
