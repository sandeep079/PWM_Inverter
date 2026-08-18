cmake_minimum_required(VERSION 3.22)

# System settings
set(CMAKE_SYSTEM_NAME Generic)
set(CMAKE_SYSTEM_PROCESSOR arm)

# Bypass full link check during sanity test
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)

# Toolchain definitions
set(CMAKE_C_COMPILER arm-none-eabi-gcc)
set(CMAKE_CXX_COMPILER arm-none-eabi-g++)
set(CMAKE_ASM_COMPILER arm-none-eabi-gcc)
set(CMAKE_OBJCOPY arm-none-eabi-objcopy)
set(CMAKE_OBJDUMP arm-none-eabi-objdump)
set(CMAKE_SIZE arm-none-eabi-size)

# Target CPU Flags split into a CMake LIST (unquoted items)
set(CPU_FLAGS 
    -mcpu=cortex-m7 
    -mthumb 
    -mfpu=fpv5-sp-d16 
    -mfloat-abi=hard
)

# Pass CPU flags during initialization
add_compile_options(${CPU_FLAGS})
add_link_options(${CPU_FLAGS})

# Compiler standards
set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS ON)

if(NOT CMAKE_BUILD_TYPE)
set(CMAKE_BUILD_TYPE "Debug")
endif()

set(CMAKE_PROJECT_NAME PWM_INVERTER)
set(CMAKE_EXPORT_COMPILE_COMMANDS TRUE)

# Core project settings
project(${CMAKE_PROJECT_NAME} C CXX ASM)

# Define path to the linker script
set(LINKER_SCRIPT ${CMAKE_CURRENT_SOURCE_DIR}/STM32F767xx_FLASH.ld)

# Add executable
add_executable(${CMAKE_PROJECT_NAME})

# Add STM32CubeMX generated sources
add_subdirectory(cmake/stm32cubemx)

# Link libraries (Plain signature)
target_link_libraries(${CMAKE_PROJECT_NAME}
stm32cubemx
m
)

# Target Linker Options
target_link_options(${CMAKE_PROJECT_NAME} PRIVATE
-T${LINKER_SCRIPT}
--specs=nano.specs
-Wl,-Map=${CMAKE_PROJECT_NAME}.map,--cref
-Wl,--gc-sections
)