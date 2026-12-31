cmake_minimum_required(VERSION 3.24)
project(VcpdfrGear LANGUAGES CXX)

# The VISE SDK: pass -DCMAKE_PREFIX_PATH=<unpacked VISE-Developer-SDK>
find_package(VISE CONFIG REQUIRED)

add_library(vcpdfr_gear MODULE src/main.cpp src/game.cpp)
target_link_libraries(vcpdfr_gear PRIVATE vise::sdk_cpp)
set_target_properties(vcpdfr_gear PROPERTIES PREFIX "" SUFFIX ".asi")
if(MSVC)
    target_compile_options(vcpdfr_gear PRIVATE /W4 /permissive- /utf-8)
endif()
