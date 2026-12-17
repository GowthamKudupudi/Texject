# list does not recognize sub-command FILTER for version 3.5
cmake_minimum_required (VERSION 3.6)
project (txj CXX C)
include (GNUInstallDirs)
message ("Generating build procedure for ${PROJECT_NAME} ...")

message ("Extropolating build type ...")
string (REPLACE ${CMAKE_CURRENT_SOURCE_DIR} "" SRC_RLTV_BLD_DIR
   ${PROJECT_BINARY_DIR}
)
message ("SRC_RLTV_BLD_DIR: ${SRC_RLTV_BLD_DIR}")
set (BUILD_TARGET "${SRC_RLTV_BLD_DIR}")
message ("BUILD_TARGET: ${BUILD_TARGET}")

if (EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/../Texject")
   if (NOT TARGET logger)
      add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/../logger
         ${CMAKE_CURRENT_SOURCE_DIR}/../logger/${SRC_RLTV_BLD_DIR})
   endif ()
   if (NOT TARGET ferrybase)
      add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/../ferrybase
         ${CMAKE_CURRENT_SOURCE_DIR}/../ferrybase/${SRC_RLTV_BLD_DIR})
   endif ()
endif ()
if (DEFINED _DEBUG)
ADD_DEFINITIONS(-D_DEBUG=${_DEBUG})
endif()
set (VERSION_MAJOR 1)
set (VERSION_MINOR 0)
set (Umbrella "ferryfair")

# configure a header file to pass some of the CMake settings
# to the source code
configure_file (
   "${PROJECT_SOURCE_DIR}/config.h.in"
   "${PROJECT_BINARY_DIR}/config.h"
)
configure_file(
   "${PROJECT_SOURCE_DIR}/pkgconfig.pc.in"
   "${PROJECT_BINARY_DIR}/pkgconfig.pc"
)

# macOS specific code
if (${CMAKE_SYSTEM_NAME} MATCHES "Darwin")
   set(macOS ON)
   message("Texject: macOS ON")
endif (${CMAKE_SYSTEM_NAME} MATCHES "Darwin")

# Linux specific code
if (${CMAKE_SYSTEM_NAME} MATCHES "Linux")
   set(Linux ON)
endif (${CMAKE_SYSTEM_NAME} MATCHES "Linux")

# Windows specific code
if (${CMAKE_SYSTEM_NAME} MATCHES "Windows")
   set (Windows ON)
endif (${CMAKE_SYSTEM_NAME} MATCHES "Windows")

if(NOT LINKAGE)
   set(LINKAGE "STATIC")
   message("Building static by default")
else(NOT LINKAGE)
   string(TOUPPER "${LINKAGE}" LINKAGE)
endif()

set (CMAKE_CXX_STANDARD_REQUIRED ON)
set (GCC_COVERAGE_LINK_FLAGS "-fPIC")
if (NOT macOS)
   set (CMAKE_CXX_STANDARD 23)
   set (GCC_COVERAGE_LINK_FLAGS 
      "${GCC_COVERAGE_LINK_FLAGS} -Wl,-unresolved-symbols=ignore-in-shared-libs"
   )
endif ()
if (macOS)
   set (GCC_COVERAGE_COMPILE_FLAGS "-std=c++23 -stdlib=libc++ ${GCC_COVERAGE_COMPILE_FLAGS}")
   # txj is a library too, so symbols such as fflAllowedType/fflAllowedBlks
   # are defined by the final application rather than by libtxj itself.
   set (CMAKE_SHARED_LINKER_FLAGS
      "${CMAKE_SHARED_LINKER_FLAGS} -Wl,-undefined,dynamic_lookup")
endif()   

if (DEFINED _DEBUG)
   set (GCC_COVERAGE_COMPILE_FLAGS "${GCC_COVERAGE_COMPILE_FLAGS} -fsanitize=address -g -O0 -fno-omit-frame-pointer")
   set (GCC_COVERAGE_COMPILE_FLAGS "${GCC_COVERAGE_COMPILE_FLAGS} -g -O0")
endif ()
set (CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} ${GCC_COVERAGE_COMPILE_FLAGS} -Wno-changes-meaning")
set (
   CMAKE_EXE_LINKER_FLAGS
   "${CMAKE_EXE_LINKER_FLAGS} ${GCC_COVERAGE_LINK_FLAGS}"
)

file(GLOB HEADERS [a-zA-Z0-9_]*.h)
file(GLOB SOURCES [a-zA-Z0-9_]*.cpp)
list(FILTER HEADERS EXCLUDE REGEX "^\\..+")
list(FILTER SOURCES EXCLUDE REGEX "^\\..+")
list(APPEND HEADERS "config.h.in" ${PROJECT_BINARY_DIR}/config.h)
include_directories(${PROJECT_BINARY_DIR} ${CMAKE_CURRENT_SOURCE_DIR})
include_directories (
   ".."
   "../logger"
   "../ferrybase"
)
include_directories(${CMAKE_INSTALL_FULL_INCLUDEDIR}/${Umbrella})
link_directories("${CMAKE_INSTALL_FULL_LIBDIR}")
if (macOS)
   link_directories(/opt/local/lib)
endif()
if(CMAKE_CONFIGURATION_TYPES)
   link_directories("../ferrybase/${BUILD_TARGET}/$(ConfigurationName)")
   link_directories("../logger/${BUILD_TARGET}/$(ConfigurationName)")
else(CMAKE_CONFIGURATION_TYPES)
   link_directories("../ferrybase/${BUILD_TARGET}")
   link_directories("../logger/${BUILD_TARGET}")
endif()
MESSAGE("CMAKE_INSTALL_FULL_INCLUDEDIR ${CMAKE_INSTALL_FULL_INCLUDEDIR}")
MESSAGE("CMAKE_INSTALL_INCLUDEDIR ${CMAKE_INSTALL_INCLUDEDIR}")
MESSAGE("CMAKE_INSTALL_FULL_LIBDIR ${CMAKE_INSTALL_FULL_LIBDIR}")
if (${LINKAGE} MATCHES "STATIC")
   add_library(${PROJECT_NAME} STATIC ${SOURCES} ${HEADERS})
else ()
   add_library(${PROJECT_NAME} SHARED ${SOURCES} ${HEADERS})
endif ()
set_target_properties(${PROJECT_NAME}
   PROPERTIES
   VERSION ${VERSION_MAJOR}.${VERSION_MINOR}
   SOVERSION ${VERSION_MAJOR}
)
target_link_libraries(${PROJECT_NAME} logger ferrybase)

# Build dependencies with independently discardable function/data sections.
if (LINKAGE STREQUAL "STATIC")
	if (NOT CMAKE_SYSTEM_NAME STREQUAL "Linux")
		message(FATAL_ERROR "Selective bundling requires GNU/Linux")
	endif ()
	foreach (section_target txj logger ferrybase)
		target_compile_options(${section_target} PRIVATE
			-ffunction-sections -fdata-sections)
	endforeach ()
	foreach (dependency logger ferrybase)
		if (NOT TARGET ${dependency})
			message(FATAL_ERROR "Bundling txj requires target ${dependency}")
		endif ()
		get_target_property(dependency_type ${dependency} TYPE)
		if (NOT dependency_type STREQUAL "STATIC_LIBRARY")
			message(FATAL_ERROR "Bundling txj requires static ${dependency}")
		endif ()
	endforeach ()

	# Recreate txj's archive before merging whenever a dependency changes.
	set_property(TARGET txj APPEND PROPERTY LINK_DEPENDS
		"$<TARGET_FILE:logger>" "$<TARGET_FILE:ferrybase>")
	set(bundle_script "${CMAKE_CURRENT_SOURCE_DIR}/cmake/BundleStatic.cmake")
	set_property(TARGET txj APPEND PROPERTY LINK_DEPENDS "${bundle_script}")
	# Check the archive before replacing the ordinary txj archive.
	add_custom_command(TARGET txj POST_BUILD
		COMMAND "${CMAKE_COMMAND}"
			"-DNM=${CMAKE_NM}" "-DLD=${CMAKE_LINKER}"
			"-DOBJCOPY=${CMAKE_OBJCOPY}"
			"-DAR=${CMAKE_AR}"
			"-DTXJ=$<TARGET_FILE:txj>"
			"-DLOGGER=$<TARGET_FILE:logger>"
			"-DBASE=$<TARGET_FILE:ferrybase>"
			-P "${bundle_script}"
		COMMENT "Bundling reachable logger/ferrybase sections into libtxj"
		VERBATIM)
endif ()
install(TARGETS ${PROJECT_NAME} DESTINATION ${CMAKE_INSTALL_LIBDIR})
install(FILES ${HEADERS} DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/${Umbrella})
install(FILES "${PROJECT_BINARY_DIR}/config.h"
   DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/${Umbrella}
   RENAME ${PROJECT_NAME}Config.h
)
install(FILES "${PROJECT_BINARY_DIR}/pkgconfig.pc"
   DESTINATION ${CMAKE_INSTALL_LIBDIR}/pkgconfig
   RENAME "${PROJECT_NAME}.pc"
)
install(FILES "${PROJECT_BINARY_DIR}/pkgconfig.pc"
   DESTINATION ${CMAKE_INSTALL_DATAROOTDIR}/pkgconfig
   RENAME "${PROJECT_NAME}.pc"
)

if (BUILD_TESTING)
   message("${PROJECT_NAME}: BUILD_TESTS: ${BUILD_TESTS}")
   include(CTest)
   #set (GCC_COVERAGE_COMPILE_FLAGS "-std=c++23")
    #set (GCC_COVERAGE_LINK_FLAGS "-ltxj -lbase -llogger")
   #include_directories (${CMAKE_CURRENT_SOURCE_DIR} "/usr/local/include/ferryfair")
   #link_directories (${PROJECT_BINARY_DIR})
   set (CMAKE_CXX_FLAGS "${GCC_COVERAGE_COMPILE_FLAGS}")
   set (CMAKE_EXE_LINKER_FLAGS "${CMAKE_EXE_LINKER_FLAGS} ${GCC_COVERAGE_LINK_FLAGS}")
   message("CMAKE_CXX_FLAGS: ${CMAKE_CXX_FLAGS}")
   add_executable(testUnits
      tests/testUnits.cpp
      tests/
   )
   target_link_libraries(testUnits txj logger ferrybase)
   if (${LINKAGE} MATCHES "DYNAMIC")
      if (macOS)
         target_link_libraries(testUnits xml2 pthread ssl crypto z
           icuuc icudata icui18n jpeg)
      else ()
         target_link_libraries(testUnits xml2 pthread ssl crypto z rt
           icuuc icudata icui18n jpeg)
      endif ()
   endif ()
   target_include_directories(testUnits PUBLIC
      ${CMAKE_CURRENT_SOURCE_DIR}
      ${CMAKE_INSTALL_FULL_INCLUDEDIR}/${Umbrella}
   )
   message("INSTALL_INTERFACE:include/${Umbrella}:"
      $<INSTALL_INTERFACE:include/${Umbrella}>
   )
   add_executable(IteratorIncrement tests/iteratorincrement.cpp)
   target_link_libraries(IteratorIncrement txj logger ferrybase)
   target_include_directories(IteratorIncrement PUBLIC
      ${CMAKE_CURRENT_SOURCE_DIR}
      ${CMAKE_INSTALL_FULL_INCLUDEDIR}/${Umbrella}
   )
   add_executable(test_ambiguity tests/test_ambiguity.cpp)

   add_test(test1 testUnits)
   add_test(test2 IteratorIncrement)
   add_test(test3 test_ambiguity)
endif()
