cmake_minimum_required(VERSION 3.20)

# 未显式指定 toolchain 时，自动使用 VCPKG_ROOT 环境变量中的 vcpkg
if(NOT DEFINED CMAKE_TOOLCHAIN_FILE AND DEFINED ENV{VCPKG_ROOT} AND EXISTS "$ENV{VCPKG_ROOT}/scripts/buildsystems/vcpkg.cmake")
    set(CMAKE_TOOLCHAIN_FILE "$ENV{VCPKG_ROOT}/scripts/buildsystems/vcpkg.cmake" CACHE FILEPATH "vcpkg toolchain file")
endif()

project(FuckKook LANGUAGES C CXX ASM_MASM)

if(NOT WIN32 OR NOT MSVC)
    message(FATAL_ERROR "FuckKook 仅支持 Windows MSVC 工具链（依赖 MASM 与 Detours）。")
endif()

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# vcpkg 中的 detours 不提供 CMake config，只提供头文件目录与静态库
find_path(DETOURS_INCLUDE_DIR NAMES detours/detours.h REQUIRED)
if(DEFINED VCPKG_INSTALLED_DIR AND DEFINED VCPKG_TARGET_TRIPLET)
    set(_detours_prefix "${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}")
    find_library(DETOURS_LIBRARY_RELEASE NAMES detours PATHS "${_detours_prefix}/lib" NO_DEFAULT_PATH REQUIRED)
    find_library(DETOURS_LIBRARY_DEBUG NAMES detours PATHS "${_detours_prefix}/debug/lib" NO_DEFAULT_PATH)
else()
    find_library(DETOURS_LIBRARY_RELEASE NAMES detours REQUIRED)
endif()
if(NOT DETOURS_LIBRARY_DEBUG)
    set(DETOURS_LIBRARY_DEBUG "${DETOURS_LIBRARY_RELEASE}")
endif()
find_program(POWERSHELL_EXECUTABLE NAMES powershell pwsh REQUIRED)

# payload.js 变更时自动重新生成 kookclean_payload.h（输出到构建目录，不污染源码树）
set(PAYLOAD_HEADER "${CMAKE_CURRENT_BINARY_DIR}/generated/kookclean_payload.h")
add_custom_command(
    OUTPUT "${PAYLOAD_HEADER}"
    COMMAND "${CMAKE_COMMAND}" -E make_directory "${CMAKE_CURRENT_BINARY_DIR}/generated"
    COMMAND "${POWERSHELL_EXECUTABLE}" -NoProfile -ExecutionPolicy Bypass
            -File "${CMAKE_CURRENT_SOURCE_DIR}/tools/gen-payload-header.ps1"
            -Payload "${CMAKE_CURRENT_SOURCE_DIR}/UserFiles/payload.js"
            -Out "${PAYLOAD_HEADER}"
    DEPENDS
        "${CMAKE_CURRENT_SOURCE_DIR}/UserFiles/payload.js"
        "${CMAKE_CURRENT_SOURCE_DIR}/tools/gen-payload-header.ps1"
    COMMENT "Generating kookclean_payload.h from payload.js"
    VERBATIM
)

if(CMAKE_SIZEOF_VOID_P EQUAL 8)
    set(VERSION_ASM "${CMAKE_CURRENT_SOURCE_DIR}/GeneratedFiles/version_x64.asm")
else()
    set(VERSION_ASM "${CMAKE_CURRENT_SOURCE_DIR}/GeneratedFiles/version_x86.asm")
endif()

add_library(version SHARED
    GeneratedFiles/version.c
    GeneratedFiles/version_DllMain.c
    ${VERSION_ASM}
    UserFiles/UserImplementations.cpp
    UserFiles/easteregg.cpp
    UserFiles/kookclean_browser.cpp
    UserFiles/kookclean_common.cpp
    UserFiles/kookclean_inject.cpp
    UserFiles/patcher.cpp
    ${PAYLOAD_HEADER}
)

target_include_directories(version PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/UserFiles"
    "${CMAKE_CURRENT_BINARY_DIR}/generated"
    "${DETOURS_INCLUDE_DIR}"
)

target_compile_definitions(version PRIVATE
    UNICODE
    _UNICODE
    WINMM_EXPORTS
    _USRDLL
    $<$<EQUAL:${CMAKE_SIZEOF_VOID_P},4>:WIN32>
)

target_compile_options(version PRIVATE
    $<$<COMPILE_LANGUAGE:C,CXX>:/utf-8>
    $<$<COMPILE_LANGUAGE:C,CXX>:/W3>
    $<$<COMPILE_LANGUAGE:C,CXX>:/sdl>
    $<$<COMPILE_LANGUAGE:C,CXX>:/permissive->
    $<$<COMPILE_LANGUAGE:C,CXX>:/Brepro>
)

target_link_libraries(version PRIVATE
    debug "${DETOURS_LIBRARY_DEBUG}"
    optimized "${DETOURS_LIBRARY_RELEASE}"
    ws2_32
)

target_link_options(version PRIVATE
    /SUBSYSTEM:WINDOWS
    /Brepro
    /PDBALTPATH:%_PDB%
    $<$<EQUAL:${CMAKE_SIZEOF_VOID_P},4>:/SAFESEH:NO>
    $<$<CONFIG:Release>:/DEBUG>
)

# 启动器：x64 单文件静态 CRT，无第三方依赖
option(BUILD_LAUNCHER "构建 StartKOOK 启动器" ON)
if(BUILD_LAUNCHER)
    add_executable(StartKOOK WIN32 tools/launcher/launcher.cpp)
    target_compile_definitions(StartKOOK PRIVATE UNICODE _UNICODE)
    target_compile_options(StartKOOK PRIVATE /utf-8 /Brepro)
    target_link_options(StartKOOK PRIVATE /Brepro)
    target_link_libraries(StartKOOK PRIVATE user32)
    set_target_properties(StartKOOK PROPERTIES
        MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>"
    )
endif()
