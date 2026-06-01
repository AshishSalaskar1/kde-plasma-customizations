cmake_minimum_required(VERSION 3.16)

project(wallpaper-hotspot-launcher VERSION 0.1.0 LANGUAGES CXX)

find_package(ECM 6.0.0 QUIET NO_MODULE)

if(ECM_FOUND)
    set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
    include(KDEInstallDirs)
    include(KDECMakeSettings)
    include(KDECompilerSettings NO_POLICY_SCOPE)
    find_package(KF6Package QUIET)
endif()

set(APPLET_PACKAGE_ID com.github.ashish.wallpaperhotspotlauncher)

if(KF6Package_FOUND)
    kpackage_install_package(package ${APPLET_PACKAGE_ID} plasma/plasmoids)
else()
    message(STATUS "KF6Package not found; skipping CMake package install target. Use scripts/install-local.sh for local development installs.")
endif()

# Native launcher helper sources will be added in a later phase.
add_subdirectory(src)